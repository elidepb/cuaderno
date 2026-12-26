import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/app.dart';
import 'package:cuaderno/core/db/app_database.dart';
import 'package:cuaderno/core/db/database_provider.dart';
import 'package:cuaderno/core/db/categories_repository.dart';
import 'package:cuaderno/core/db/notes_repository.dart';
import 'package:cuaderno/core/media/file_store.dart';
import 'package:cuaderno/core/media/media_providers.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:cuaderno/core/theme/cuaderno_colors.dart';
import 'package:cuaderno/core/theme/paper_palette.dart';
import 'package:cuaderno/features/editor/audio_block.dart';
import 'package:cuaderno/features/editor/local_image_block.dart';
import 'package:cuaderno/features/editor/note_editor_toolbar.dart';
import 'package:cuaderno/features/editor/video_block.dart';
import 'package:cuaderno/l10n/es.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase database;
  late Directory mediaDir;
  late FileStore fileStore;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.ensureOpen();
    mediaDir = await Directory.systemTemp.createTemp('cuaderno-media-');
    fileStore = FileStore(documentsDirectory: () async => mediaDir);
  });

  tearDown(() async {
    await database.close();
    if (mediaDir.existsSync()) {
      await mediaDir.delete(recursive: true);
    }
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          fileStoreProvider.overrideWithValue(fileStore),
        ],
        child: const CuadernoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmountApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.idle();
    await tester.pump();
    await tester.pump(Duration.zero);
  }

  Future<void> pumpEditor(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(TextField).evaluate().isNotEmpty) return;
    }
  }

  testWidgets('la lista vacía muestra Cuaderno sobre fondo blanco', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text(Es.notesTitle), findsOneWidget);
    expect(find.text(Es.notesEmptyTitle), findsOneWidget);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(
      scaffold.backgroundColor ?? CuadernoColors.background,
      CuadernoColors.background,
    );

    await unmountApp(tester);
  });

  testWidgets('las rutas de buscar y ajustes siguen abriendo con volver', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip(Es.search));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(Es.searchTitle), findsOneWidget);
    expect(find.text(Es.searchHelp), findsOneWidget);
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Es.settings));
    await tester.pumpAndSettle();
    expect(find.text(Es.settingsTitle), findsOneWidget);
    expect(find.text(Es.settingsDefaultFont), findsOneWidget);
    expect(find.text(Es.fontSans), findsWidgets);
    expect(find.text(Es.fontSerif), findsWidgets);
    expect(find.text(Es.fontMono), findsWidgets);
    await tester.scrollUntilVisible(find.text(Es.settingsFontAttribution), 200);
    expect(find.text(Es.settingsFontAttribution), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('attr-font-inter')),
      200,
    );
    await tester.tap(find.byKey(const Key('attr-font-inter')));
    await tester.pumpAndSettle();
    expect(find.text(Es.fontLicenseOfl), findsOneWidget);
    expect(find.textContaining('SIL OPEN FONT LICENSE'), findsOneWidget);
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Es.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('open-about')), 200);
    await tester.tap(find.byKey(const Key('open-about')));
    await tester.pumpAndSettle();
    expect(find.text(Es.aboutTitle), findsOneWidget);
    expect(find.text(Es.aboutEditorLicense), findsOneWidget);
    expect(find.textContaining('MPL'), findsWidgets);
    expect(find.text(Es.aboutFontsLicense), findsOneWidget);
    await tester.tap(find.byKey(const Key('about-notice')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mozilla Public License'), findsOneWidget);
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    expect(find.text(Es.notesTitle), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('crear, autoguardar, reabrir y borrar una nota', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);
    expect(find.text(Es.newNoteTitle), findsOneWidget);
    expect(find.byTooltip(Es.toolbarHeading1), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Lista del mercado');
    await _enterEditorText(tester, 'Leche y pan');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    expect(find.text(Es.notesEmptyTitle), findsNothing);
    expect(find.text('Lista del mercado'), findsOneWidget);
    expect(find.text('Leche y pan'), findsOneWidget);

    await tester.tap(find.text('Lista del mercado'));
    await pumpEditor(tester);
    expect(_editorText('Leche y pan'), findsOneWidget);

    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Es.delete));
    await tester.pumpAndSettle();
    expect(find.text(Es.deleteNoteTitle), findsOneWidget);
    await tester.tap(find.text(Es.cancel));
    await tester.pumpAndSettle();
    expect(find.text('Lista del mercado'), findsOneWidget);

    await tester.tap(find.byTooltip(Es.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Es.delete).last);
    await tester.pumpAndSettle();

    expect(find.text('Lista del mercado'), findsNothing);
    expect(find.text(Es.notesEmptyTitle), findsOneWidget);
    expect(find.text(Es.noteDeleted), findsOneWidget);
    expect(find.text(Es.undo), findsOneWidget);

    await tester.tap(find.text(Es.undo));
    await tester.pumpAndSettle();
    expect(find.text('Lista del mercado'), findsOneWidget);

    await tester.tap(find.byTooltip(Es.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Es.delete).last);
    await tester.pumpAndSettle();
    expect(find.text(Es.noteDeleted), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(Es.noteDeleted), findsNothing);
    expect(find.text('Lista del mercado'), findsNothing);
    expect(find.text(Es.notesEmptyTitle), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('una nota de texto de la fase 1 se abre y se sigue editando', (
    tester,
  ) async {
    final repo = NotesRepository(database);
    final created = await repo.createNote(
      title: 'Nota vieja',
      body: 'Texto de la fase 1',
    );

    await pumpApp(tester);
    await tester.tap(find.text('Nota vieja'));
    await pumpEditor(tester);

    expect(_editorText('Texto de la fase 1'), findsOneWidget);

    await _enterEditorText(tester, 'Texto de la fase 1 editado');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    final saved = await repo.getNote(created.id);
    expect(saved?.plainText, contains('editado'));
    expect(find.textContaining('editado'), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('el preview de la lista no muestra JSON', (tester) async {
    final repo = NotesRepository(database);
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          headingNode(level: 1, text: 'Acta'),
          paragraphNode(
            delta: Delta()..insert('Hola', attributes: {'bold': true}),
          ),
        ],
      ),
    );
    await repo.createNote(
      title: 'Acta',
      bodyJson: encodeNoteDocument(document),
    );

    await pumpApp(tester);
    expect(find.text('Acta'), findsWidgets);
    expect(find.text('Acta Hola'), findsOneWidget);
    expect(find.textContaining('{'), findsNothing);
    expect(find.textContaining('bold'), findsNothing);

    await unmountApp(tester);
  });

  testWidgets('buscar con 1 carácter no consulta y 2 encuentran la nota', (
    tester,
  ) async {
    final repo = NotesRepository(database);
    await repo.createNote(title: 'Viajes 2027', body: 'Cusco y Lima');
    await repo.createNote(title: 'Compras', body: 'Leche y pan');

    await pumpApp(tester);
    await tester.tap(find.byTooltip(Es.search));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(find.byType(TextField), 'V');
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text(Es.searchHelp), findsOneWidget);
    expect(find.text('Viajes 2027'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Via');
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();
    expect(find.text('Viajes 2027'), findsOneWidget);
    expect(find.text('Compras'), findsNothing);

    await tester.tap(find.text('Viajes 2027'));
    await pumpEditor(tester);
    expect(find.text(Es.noteTitle), findsOneWidget);
    await tester.tap(find.byTooltip(Es.back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text(Es.searchTitle), findsOneWidget);
    expect(find.text('Viajes 2027'), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('una nota nueva usa la fuente de Ajustes y hoja blanca', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip(Es.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('default-font-serif')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);

    final titleField = tester.widget<TextField>(find.byType(TextField).first);
    expect(titleField.style?.fontFamily, 'SourceSerif4');

    final paper = tester.widget<ColoredBox>(
      find.byKey(const Key('note-paper')),
    );
    expect(paper.color, parsePaperColor(PaperPalette.whiteHex));

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(
      scaffold.backgroundColor ?? CuadernoColors.background,
      CuadernoColors.background,
    );

    await tester.enterText(find.byType(TextField).first, 'Nota serif');
    await _enterEditorText(tester, 'Cuerpo serif');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    expect(find.text('Nota serif'), findsOneWidget);
    final notes = await tester.runAsync(
      () => NotesRepository(database).watchNotes().first,
    );
    expect(notes, hasLength(1));
    expect(notes!.first.fontFamily, 'serif');
    expect(notes.first.paperColor, '#FFFFFF');

    await unmountApp(tester);
  });

  testWidgets('fuente y color se conservan al salir y volver', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);
    await tester.enterText(find.byType(TextField).first, 'Hoja crema');
    await _enterEditorText(tester, 'Texto de prueba');
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.byKey(const Key('editor-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Es.chooseFont));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Es.fontMono));
    await pumpEditor(tester);

    await tester.tap(find.byKey(const Key('editor-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Es.choosePaper));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(Es.paperCream));
    await pumpEditor(tester);

    final paper = tester.widget<ColoredBox>(
      find.byKey(const Key('note-paper')),
    );
    expect(paper.color, parsePaperColor('#F4EBD8'));
    final titleField = tester.widget<TextField>(find.byType(TextField).first);
    expect(titleField.style?.fontFamily, 'SourceCodePro');

    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    final cardColors = tester
        .widgetList<Material>(
          find.ancestor(
            of: find.text('Hoja crema'),
            matching: find.byType(Material),
          ),
        )
        .map((material) => material.color)
        .toList();
    expect(cardColors, contains(parsePaperColor('#F4EBD8')));

    await tester.tap(find.text('Hoja crema'));
    await pumpEditor(tester);
    expect(
      tester.widget<ColoredBox>(find.byKey(const Key('note-paper'))).color,
      parsePaperColor('#F4EBD8'),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).first).style?.fontFamily,
      'SourceCodePro',
    );

    final notes = await tester.runAsync(
      () => NotesRepository(database).watchNotes().first,
    );
    expect(notes!.single.fontFamily, 'mono');
    expect(notes.single.paperColor, '#F4EBD8');

    await unmountApp(tester);
  });

  testWidgets('filtros de categoría, color y tipo, y quitar filtros', (
    tester,
  ) async {
    final notes = NotesRepository(database);
    final categories = CategoriesRepository(database);
    final work = await categories.createCategory('Trabajo');
    final cream = await notes.createNote(
      title: 'Nota crema',
      body: 'Hoja crema',
      paperColor: '#F4EBD8',
      categoryId: work.id,
    );
    await notes.createNote(
      title: 'Nota blanca',
      body: 'Hoja blanca',
      paperColor: '#FFFFFF',
    );
    final mixed = await notes.createNote(
      title: 'Mixta',
      bodyJson: encodeNoteDocument(
        Document(
          root: Node(
            type: 'page',
            children: [
              paragraphNode(text: 'Cuerpo mixto'),
              todoListNode(checked: false, text: 'Pendiente mixto'),
              TableNode.fromList([
                ['A1', 'B1'],
              ]).node,
            ],
          ),
        ),
      ),
    );

    await pumpApp(tester);
    expect(find.text('Nota crema'), findsOneWidget);
    expect(find.text('Nota blanca'), findsOneWidget);
    expect(find.text('Mixta'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('category-${work.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Nota crema'), findsOneWidget);
    expect(find.text('Nota blanca'), findsNothing);
    expect(find.text('Mixta'), findsNothing);
    expect(find.byKey(const Key('chip-category')), findsOneWidget);

    await tester.tap(find.byKey(const Key('clear-filters')));
    await tester.pumpAndSettle();
    expect(find.text('Nota blanca'), findsOneWidget);
    expect(find.text('Mixta'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter-paper')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-paper-crema')));
    await tester.pumpAndSettle();
    expect(find.text('Nota crema'), findsOneWidget);
    expect(find.text('Nota blanca'), findsNothing);

    await tester.tap(find.byKey(const Key('clear-filters')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-type-checklist')));
    await tester.pumpAndSettle();
    expect(find.text('Mixta'), findsOneWidget);
    expect(find.text('Nota crema'), findsNothing);

    await tester.tap(find.byKey(const Key('clear-filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-type-table')));
    await tester.pumpAndSettle();
    expect(find.text('Mixta'), findsOneWidget);
    expect(find.text('Nota blanca'), findsNothing);

    await tester.tap(find.byKey(const Key('clear-filters')));
    await tester.pumpAndSettle();
    expect(find.text('Nota crema'), findsOneWidget);
    expect(find.text('Nota blanca'), findsOneWidget);
    expect(find.text('Mixta'), findsOneWidget);
    expect(cream.paperColor, '#F4EBD8');
    expect(mixed.types, contains('checklist'));

    await unmountApp(tester);
  });

  testWidgets('el editor ofrece cámara y galería para insertar imagen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('toolbar-image')),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('toolbar-image')));
    await tester.pumpAndSettle();

    expect(find.text(Es.insertImageTitle), findsOneWidget);
    expect(find.text(Es.insertFromCamera), findsOneWidget);
    expect(find.text(Es.insertFromGallery), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('el editor ofrece grabar audio e insertar video', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('toolbar-audio')),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('toolbar-audio')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('toolbar-video')),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('toolbar-video')));
    await tester.pumpAndSettle();

    expect(find.text(Es.insertVideoTitle), findsOneWidget);
    expect(find.byKey(const Key('insert-video-from-gallery')), findsOneWidget);
    expect(find.byKey(const Key('insert-video-from-camera')), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('si falta el archivo de imagen se muestra el recuadro', (
    tester,
  ) async {
    final repo = NotesRepository(database, fileStore: fileStore);
    final created = await repo.createNote(title: 'Foto rota', body: '');
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          localImageNodeForNote(
            noteId: created.id,
            attachmentId: 'img-ausente',
          ),
          paragraphNode(),
        ],
      ),
    );
    await repo.saveNote(
      id: created.id,
      title: 'Foto rota',
      bodyJson: encodeNoteDocument(document),
    );

    await pumpApp(tester);
    await tester.tap(find.text('Foto rota'));
    await pumpEditor(tester);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const Key('missing-image')).evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.byKey(const Key('missing-image')), findsOneWidget);
    expect(find.text(Es.imageMissing), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('si falta el audio o el video se muestra el recuadro', (
    tester,
  ) async {
    final repo = NotesRepository(database, fileStore: fileStore);
    final created = await repo.createNote(title: 'Medios rotos', body: '');
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          localAudioNodeForNote(
            noteId: created.id,
            attachmentId: 'aud-ausente',
            durationMs: 4000,
          ),
          localVideoNodeForNote(
            noteId: created.id,
            attachmentId: 'vid-ausente',
            relativePath: 'media/${created.id}/vid-ausente.mp4',
            durationMs: 5000,
          ),
          paragraphNode(),
        ],
      ),
    );
    await repo.saveNote(
      id: created.id,
      title: 'Medios rotos',
      bodyJson: encodeNoteDocument(document),
    );

    await pumpApp(tester);
    await tester.tap(find.text('Medios rotos'));
    await pumpEditor(tester);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const Key('missing-audio')).evaluate().isNotEmpty &&
          find.byKey(const Key('missing-video')).evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.byKey(const Key('missing-audio')), findsOneWidget);
    expect(find.byKey(const Key('missing-video')), findsOneWidget);
    expect(find.text(Es.imageMissing), findsNWidgets(2));

    await unmountApp(tester);
  });

  testWidgets('una URL escrita se guarda como tipo url y queda enlazada', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);

    await tester.enterText(find.byType(TextField).first, 'Enlace');
    await _enterEditorText(tester, 'ver https://example.com/nota');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    final notes = await tester.runAsync(
      () => NotesRepository(database).listNotes(),
    );
    expect(notes, isNotNull);
    expect(notes, hasLength(1));
    expect(notes!.first.types, contains('url'));
    expect(notes.first.bodyJson, contains('href'));
    expect(notes.first.bodyJson, contains('https://example.com/nota'));

    await unmountApp(tester);
  });

  testWidgets('mantener pulsado un enlace permite editarlo', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);

    await tester.enterText(find.byType(TextField).first, 'Enlace');
    await _enterEditorText(tester, 'https://example.com/nota');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    await tester.longPress(_editorText('https://example.com/nota'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(Es.editLinkTitle), findsOneWidget);
    expect(find.byKey(const Key('note-link-edit-field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('note-link-edit-field')),
      'https://example.com/editado',
    );
    await tester.tap(find.text(Es.saveLink));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(_editorText('https://example.com/editado'), findsOneWidget);

    await tester.tap(find.byTooltip(Es.back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final notes = await tester.runAsync(
      () => NotesRepository(database).listNotes(),
    );
    expect(notes, isNotNull);
    expect(notes!.first.bodyJson, contains('https://example.com/editado'));

    await unmountApp(tester);
  });

  testWidgets('en 360 px la lista, el editor y los ajustes no desbordan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = NotesRepository(database);
    await repo.createNote(
      title: 'Nota ancha para revisar el recorte del título en la tarjeta',
      body: 'Texto de prueba con una línea suficientemente larga.',
    );

    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(Es.notesTitle), findsOneWidget);
    expect(find.byKey(const Key('filter-category')), findsOneWidget);

    await tester.tap(find.byTooltip(Es.search));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(Es.searchTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Es.settings));
    await tester.pumpAndSettle();
    expect(find.text(Es.settingsTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip(Es.back));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Nota ancha'));
    await pumpEditor(tester);
    expect(find.text(Es.noteTitle), findsOneWidget);
    expect(find.byTooltip(Es.toolbarHeading1), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(find.byType(NoteEditorToolbar), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('editor-menu')));
    await tester.pumpAndSettle();
    expect(find.text(Es.chooseFont), findsOneWidget);
    expect(find.text(Es.exportNote), findsOneWidget);
    await tester.tap(find.text(Es.exportNote));
    await tester.pumpAndSettle();
    expect(find.text(Es.exportFormatTitle), findsOneWidget);
    expect(tester.takeException(), isNull);

    await unmountApp(tester);
  });

  testWidgets('en horizontal con teclado el editor no desborda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = NotesRepository(database);
    await repo.createNote(title: 'Horizontal', body: 'Texto de la nota');

    await pumpApp(tester);
    await tester.tap(find.text('Horizontal'));
    await pumpEditor(tester);
    expect(find.byType(NoteEditorToolbar), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(find.byType(NoteEditorToolbar), findsOneWidget);
    expect(find.byType(AppFlowyEditor), findsOneWidget);
    expect(tester.takeException(), isNull);

    await unmountApp(tester);
  });

  testWidgets('TalkBack lee el título y el check de la lista marcable', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Es.newNote));
    await pumpEditor(tester);

    expect(find.bySemanticsLabel(Es.titleHint), findsWidgets);

    await tester.tap(find.byTooltip(Es.toolbarTodo));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byTooltip(Es.todoUnchecked), findsOneWidget);
    await tester.tap(find.byTooltip(Es.todoUnchecked));
    await tester.pump();
    expect(find.byTooltip(Es.todoChecked), findsOneWidget);

    await unmountApp(tester);
  });
}

Finder _editorText(String text) {
  return find.byWidgetPredicate((widget) {
    if (widget is RichText) {
      return widget.text.toPlainText().contains(text);
    }
    return false;
  });
}

Future<void> _enterEditorText(WidgetTester tester, String text) async {
  final editor = find.byType(AppFlowyEditor);
  expect(editor, findsOneWidget);
  await tester.tap(editor);
  await tester.pump();

  final editable = find.descendant(
    of: editor,
    matching: find.byType(EditableText),
  );
  if (editable.evaluate().isNotEmpty) {
    await tester.enterText(editable.first, text);
  } else {
    tester.testTextInput.enterText(text);
  }
  await tester.pump();
}
