import 'dart:io';
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/core/db/app_database.dart';
import 'package:cuaderno/core/db/attachments_repository.dart';
import 'package:cuaderno/core/db/notes_repository.dart';
import 'package:cuaderno/core/media/file_store.dart';
import 'package:cuaderno/core/media/image_processor.dart';
import 'package:cuaderno/core/media/media_duration.dart';
import 'package:cuaderno/core/media/media_limits.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:cuaderno/core/notes/url_detect.dart';
import 'package:cuaderno/features/editor/audio_block.dart';
import 'package:cuaderno/features/editor/linkify_document.dart';
import 'package:cuaderno/features/editor/local_image_block.dart';
import 'package:cuaderno/features/editor/video_block.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

Uint8List _jpeg({required int width, required int height}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(30, 90, 160));
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('detecta http y https y recorta puntuación final', () {
    expect(
      findHttpUrls(
        'ver https://example.com/a, y http://cuaderno.local.',
      ).map((item) => item.href),
      ['https://example.com/a', 'http://cuaderno.local'],
    );
    expect(textContainsHttpUrl('sin enlace'), isFalse);
    expect(trimUrlPunctuation('https://x.test).'), 'https://x.test');
    expect(
      findHttpUrls('Https://Www.google.com').single.href,
      'https://www.google.com',
    );
    expect(
      findHttpUrls('https://facebook.com').single.href,
      'https://facebook.com',
    );
    expect(
      normalizeHttpUrl('Https://Www.google.com'),
      'https://www.google.com',
    );
  });

  test('reescala el lado largo a 2048 y rechaza más de 15 MB', () {
    final processed = processNoteImage(_jpeg(width: 3000, height: 1200));
    expect(processed.width, 2048);
    expect(processed.height, 819);
    expect(processed.jpegBytes, isNotEmpty);
    expect(processed.thumbnailBytes, isNotEmpty);

    expect(
      () => processNoteImage(Uint8List(maxImageBytes + 1)),
      throwsA(isA<ImageTooLargeException>()),
    );
    expect(
      () => processNoteImage(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<ImageDecodeException>()),
    );
  });

  test(
    'FileStore guarda JPEG relativo y borra el directorio de la nota',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'cuaderno-store-',
      );
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });
      final store = FileStore(documentsDirectory: () async => directory);
      final stored = await store.saveNoteImage(
        noteId: 'nota-1',
        attachmentId: 'img-1',
        bytes: _jpeg(width: 80, height: 40),
      );

      expect(stored.relativePath, p.join('media', 'nota-1', 'img-1.jpg'));
      expect(await (await store.resolve(stored.relativePath)).exists(), isTrue);
      expect(
        await (await store.resolve(stored.thumbnailRelativePath)).exists(),
        isTrue,
      );

      await store.deleteNoteMedia('nota-1');
      expect(
        Directory(p.join(directory.path, 'media', 'nota-1')).existsSync(),
        isFalse,
      );
    },
  );

  test('una nota con imagen y URL deriva esos tipos y no queda en blanco', () {
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          localImageNodeForNote(noteId: 'n1', attachmentId: 'a1'),
          paragraphNode(text: 'fuente https://example.com'),
        ],
      ),
    );

    expect(deriveNoteTypes(document), containsAll(['image', 'url', 'text']));
    expect(documentIsBlank(document), isFalse);
    expect(documentNeedsTrailingParagraph(document), isFalse);
    expect(collectAttachmentIds(document), {'a1'});

    final onlyImage = Document(
      root: Node(
        type: 'page',
        children: [localImageNodeForNote(noteId: 'n1', attachmentId: 'a1')],
      ),
    );
    expect(documentIsBlank(onlyImage), isFalse);
    expect(documentNeedsTrailingParagraph(onlyImage), isTrue);
  });

  test('linkify marca href en el documento del editor', () async {
    final editorState = EditorState(
      document: Document(
        root: Node(
          type: 'page',
          children: [
            paragraphNode(text: 'abrir https://example.com/fase6 ahora'),
          ],
        ),
      ),
    );
    addTearDown(editorState.dispose);

    final changed = await linkifyEditorDocument(editorState);
    expect(changed, isTrue);
    final delta = editorState.document.root.children.first.delta!;
    final linked = delta.whereType<TextInsert>().where(
      (op) => op.attributes?[AppFlowyRichTextKeys.href] is String,
    );
    expect(linked, isNotEmpty);
    expect(
      linked.first.attributes![AppFlowyRichTextKeys.href],
      'https://example.com/fase6',
    );
    expect(await linkifyEditorDocument(editorState), isFalse);
  });

  test('linkify completa una URL que se enlazó a medias', () async {
    final editorState = EditorState(
      document: Document(
        root: Node(
          type: 'page',
          children: [
            paragraphNode(
              delta: Delta(
                operations: [
                  TextInsert(
                    'https://face',
                    attributes: {AppFlowyRichTextKeys.href: 'https://face'},
                  ),
                  TextInsert('book.com'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    addTearDown(editorState.dispose);

    expect(await linkifyEditorDocument(editorState), isTrue);
    final delta = editorState.document.root.children.first.delta!;
    final linked = delta.whereType<TextInsert>().where(
      (op) => op.attributes?[AppFlowyRichTextKeys.href] is String,
    );
    expect(linked.map((op) => op.text).join(), 'https://facebook.com');
    expect(
      linked.first.attributes![AppFlowyRichTextKeys.href],
      'https://facebook.com',
    );
  });

  test('linkify normaliza un href con mayúsculas en el esquema', () async {
    final editorState = EditorState(
      document: Document(
        root: Node(
          type: 'page',
          children: [
            paragraphNode(
              delta: Delta(
                operations: [
                  TextInsert(
                    'Https://Www.google.com',
                    attributes: {
                      AppFlowyRichTextKeys.href: 'Https://Www.google.com',
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    addTearDown(editorState.dispose);

    expect(await linkifyEditorDocument(editorState), isTrue);
    final delta = editorState.document.root.children.first.delta!;
    final linked = delta.whereType<TextInsert>().firstWhere(
      (op) => op.attributes?[AppFlowyRichTextKeys.href] is String,
    );
    expect(linked.text, 'Https://Www.google.com');
    expect(
      linked.attributes![AppFlowyRichTextKeys.href],
      'https://www.google.com',
    );
  });

  test('borrar la nota elimina adjuntos y archivos de medios', () async {
    final directory = await Directory.systemTemp.createTemp('cuaderno-del-');
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();

    final store = FileStore(documentsDirectory: () async => directory);
    final attachments = AttachmentsRepository(database);
    final repo = NotesRepository(
      database,
      fileStore: store,
      attachments: attachments,
    );

    final created = await repo.createNote(title: 'Con foto', body: '');
    final stored = await store.saveNoteImage(
      noteId: created.id,
      attachmentId: 'foto-1',
      bytes: _jpeg(width: 64, height: 48),
    );
    await attachments.insertImage(
      id: 'foto-1',
      noteId: created.id,
      relativePath: stored.relativePath,
      byteSize: stored.byteSize,
      width: stored.width,
      height: stored.height,
    );
    await repo.saveNote(
      id: created.id,
      title: 'Con foto',
      bodyJson: encodeNoteDocument(
        Document(
          root: Node(
            type: 'page',
            children: [
              localImageNodeForNote(noteId: created.id, attachmentId: 'foto-1'),
              paragraphNode(),
            ],
          ),
        ),
      ),
    );

    final saved = await repo.getNote(created.id);
    expect(saved?.types, contains('image'));
    expect(await attachments.listForNote(created.id), hasLength(1));

    await repo.deleteNote(created.id);
    expect(await repo.getNote(created.id), isNull);
    expect(await attachments.listForNote(created.id), isEmpty);
    expect(
      Directory(p.join(directory.path, 'media', created.id)).existsSync(),
      isFalse,
    );
  });

  test(
    'al guardar se quitan adjuntos que ya no están en el documento',
    () async {
      final directory = await Directory.systemTemp.createTemp('cuaderno-sync-');
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });

      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.ensureOpen();

      final store = FileStore(documentsDirectory: () async => directory);
      final attachments = AttachmentsRepository(database);
      final repo = NotesRepository(
        database,
        fileStore: store,
        attachments: attachments,
      );

      final created = await repo.createNote(title: 'Limpieza', body: 'hola');
      final stored = await store.saveNoteImage(
        noteId: created.id,
        attachmentId: 'tmp-1',
        bytes: _jpeg(width: 32, height: 32),
      );
      await attachments.insertImage(
        id: 'tmp-1',
        noteId: created.id,
        relativePath: stored.relativePath,
        byteSize: stored.byteSize,
        width: stored.width,
        height: stored.height,
      );

      await repo.saveNote(id: created.id, title: 'Limpieza', body: 'hola');

      expect(await attachments.listForNote(created.id), isEmpty);
      expect(
        await (await store.resolve(stored.relativePath)).exists(),
        isFalse,
      );
    },
  );

  test('formatea duración y rechaza video fuera de límite', () {
    expect(formatMediaDuration(10000), '0:10');
    expect(formatMediaDuration(61000), '1:01');
    expect(
      videoRejectReason(byteSize: maxVideoBytes + 1),
      VideoRejectReason.tooLarge,
    );
    expect(
      videoRejectReason(
        byteSize: 1024,
        durationMs: maxVideoDuration.inMilliseconds + 1,
      ),
      VideoRejectReason.tooLong,
    );
    expect(videoRejectReason(byteSize: 1024, durationMs: 15000), isNull);
  });

  test('audio y video derivan tipos, texto plano y adjuntos', () {
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          localAudioNodeForNote(
            noteId: 'n1',
            attachmentId: 'aud-1',
            durationMs: 10000,
          ),
          localVideoNodeForNote(
            noteId: 'n1',
            attachmentId: 'vid-1',
            relativePath: FileStore.videoRelativePath('n1', 'vid-1'),
            durationMs: 15000,
          ),
        ],
      ),
    );

    expect(deriveNoteTypes(document), containsAll(['audio', 'video']));
    expect(documentIsBlank(document), isFalse);
    expect(documentNeedsTrailingParagraph(document), isTrue);
    expect(collectAttachmentIds(document), {'aud-1', 'vid-1'});
    expect(documentToPlainText(document), 'Audio · 0:10\nVideo · 0:15');
  });

  test('FileStore guarda audio y video y borra esos archivos', () async {
    final directory = await Directory.systemTemp.createTemp('cuaderno-av-');
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final store = FileStore(documentsDirectory: () async => directory);
    final audioSource = File(p.join(directory.path, 'clip.m4a'));
    final videoSource = File(p.join(directory.path, 'clip.mp4'));
    await audioSource.writeAsBytes(List<int>.filled(32, 1), flush: true);
    await videoSource.writeAsBytes(List<int>.filled(64, 2), flush: true);

    final audioPath = FileStore.audioRelativePath('nota-av', 'aud-1');
    final videoPath = FileStore.videoRelativePath('nota-av', 'vid-1');
    final thumbPath = FileStore.thumbnailRelativePath('nota-av', 'vid-1');
    expect(
      await store.saveNoteAudio(
        sourcePath: audioSource.path,
        relativePath: audioPath,
      ),
      32,
    );
    expect(
      await store.saveNoteVideo(
        sourcePath: videoSource.path,
        relativePath: videoPath,
        thumbnailBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
        thumbnailRelativePath: thumbPath,
      ),
      64,
    );
    expect(await (await store.resolve(audioPath)).exists(), isTrue);
    expect(await (await store.resolve(videoPath)).exists(), isTrue);
    expect(await (await store.resolve(thumbPath)).exists(), isTrue);

    await store.deleteAttachmentFiles(noteId: 'nota-av', attachmentId: 'aud-1');
    await store.deleteAttachmentFiles(noteId: 'nota-av', attachmentId: 'vid-1');
    expect(await (await store.resolve(audioPath)).exists(), isFalse);
    expect(await (await store.resolve(videoPath)).exists(), isFalse);
    expect(await (await store.resolve(thumbPath)).exists(), isFalse);
  });
}
