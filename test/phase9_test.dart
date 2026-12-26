import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/core/db/app_database.dart';
import 'package:cuaderno/core/db/attachments_repository.dart';
import 'package:cuaderno/core/db/notes_repository.dart';
import 'package:cuaderno/core/media/file_store.dart';
import 'package:cuaderno/core/media/orphan_sweep.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:cuaderno/core/notes/demo_seed.dart';
import 'package:cuaderno/features/editor/local_image_block.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'dart:typed_data';

Uint8List _jpeg() {
  final image = img.Image(width: 32, height: 24);
  img.fill(image, color: img.ColorRgb8(20, 80, 140));
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

void main() {
  test('deshacer restaura la nota, el índice y los adjuntos', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();

    final directory = await Directory.systemTemp.createTemp('cuaderno-undo-');
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final store = FileStore(documentsDirectory: () async => directory);
    final repo = NotesRepository(database, fileStore: store);
    final attachments = AttachmentsRepository(database);

    final created = await repo.createNote(title: 'Con foto', body: '');
    final stored = await store.saveNoteImage(
      noteId: created.id,
      attachmentId: 'foto-1',
      bytes: _jpeg(),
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
              paragraphNode(text: 'agujaUndo'),
            ],
          ),
        ),
      ),
    );

    final snapshot = await repo.deleteNoteForUndo(created.id);
    expect(snapshot, isNotNull);
    expect(await repo.getNote(created.id), isNull);
    expect(await repo.searchNotes('agujaUndo'), isEmpty);
    expect(await (await store.resolve(stored.relativePath)).exists(), isTrue);

    await repo.restoreDeletedNote(snapshot!);
    final restored = await repo.getNote(created.id);
    expect(restored?.title, 'Con foto');
    expect(restored?.createdAt, created.createdAt);
    expect(await attachments.listForNote(created.id), hasLength(1));
    expect(await repo.searchNotes('agujaUndo'), hasLength(1));
    expect(await (await store.resolve(stored.relativePath)).exists(), isTrue);
  });

  test('si no se deshace, se pueden borrar los medios de la nota', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();

    final directory = await Directory.systemTemp.createTemp('cuaderno-purge-');
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final store = FileStore(documentsDirectory: () async => directory);
    final repo = NotesRepository(database, fileStore: store);
    final created = await repo.createNote(title: 'Temporal', body: 'hola');
    await store.saveNoteImage(
      noteId: created.id,
      attachmentId: 'foto-2',
      bytes: _jpeg(),
    );

    await repo.deleteNoteForUndo(created.id);
    expect(
      Directory(p.join(directory.path, 'media', created.id)).existsSync(),
      isTrue,
    );
    await repo.purgeDeletedNoteMedia(created.id);
    expect(
      Directory(p.join(directory.path, 'media', created.id)).existsSync(),
      isFalse,
    );
  });

  test('el barrido quita medios huérfanos y conserva los vivos', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();

    final directory = await Directory.systemTemp.createTemp('cuaderno-sweep-');
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final store = FileStore(documentsDirectory: () async => directory);
    final repo = NotesRepository(database, fileStore: store);
    final attachments = AttachmentsRepository(database);

    final living = await repo.createNote(title: 'Viva', body: '');
    final stored = await store.saveNoteImage(
      noteId: living.id,
      attachmentId: 'viva-1',
      bytes: _jpeg(),
    );
    await attachments.insertImage(
      id: 'viva-1',
      noteId: living.id,
      relativePath: stored.relativePath,
      byteSize: stored.byteSize,
      width: stored.width,
      height: stored.height,
    );

    final orphanDir = Directory(p.join(directory.path, 'media', 'nota-muerta'));
    await orphanDir.create(recursive: true);
    await File(p.join(orphanDir.path, 'suelto.jpg')).writeAsBytes(_jpeg());

    final extra = File(p.join(directory.path, 'media', living.id, 'extra.jpg'));
    await extra.writeAsBytes(_jpeg());

    final removed = await sweepOrphanMedia(
      notes: repo,
      attachments: attachments,
      fileStore: store,
    );
    expect(removed, greaterThan(0));
    expect(orphanDir.existsSync(), isFalse);
    expect(extra.existsSync(), isFalse);
    expect(await (await store.resolve(stored.relativePath)).exists(), isTrue);
    expect(
      await (await store.resolve(stored.thumbnailRelativePath)).exists(),
      isTrue,
    );
  });

  test(
    'la semilla de debug crea tres notas solo si el cuaderno está vacío',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.ensureOpen();
      final repo = NotesRepository(database);

      await seedDemoNotesIfEmpty(repo);
      final first = await repo.listNotes();
      expect(first, hasLength(3));
      expect(
        first.map((note) => note.title),
        containsAll(['Lista del mercado', 'Reunión', 'Ideas']),
      );
      expect(first.any((note) => note.types.contains('checklist')), isTrue);
      expect(first.any((note) => note.types.contains('table')), isTrue);
      expect(first.any((note) => note.types.contains('url')), isTrue);

      await seedDemoNotesIfEmpty(repo);
      expect(await repo.listNotes(), hasLength(3));
    },
  );
}
