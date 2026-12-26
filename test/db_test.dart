import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/core/db/app_database.dart';
import 'package:cuaderno/core/db/notes_repository.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('la migración 1 crea tablas, FTS y la categoría General', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await database.ensureOpen();

    final tables = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type IN ('table', 'view') ORDER BY name",
        )
        .get();
    final names = tables.map((row) => row.read<String>('name')).toSet();

    expect(
      names,
      containsAll([
        'categories',
        'notes',
        'note_types',
        'attachments',
        'notes_fts',
      ]),
    );

    final category = await database
        .customSelect('SELECT id, name FROM categories')
        .getSingle();
    expect(category.read<String>('id'), generalCategoryId);
    expect(category.read<String>('name'), generalCategoryName);

    final noteCount = await database
        .customSelect('SELECT COUNT(*) AS c FROM notes')
        .getSingle();
    expect(noteCount.read<int>('c'), 0);
  });

  test('abrir la base en disco crea cuaderno.sqlite', () async {
    final directory = await Directory.systemTemp.createTemp('cuaderno-db-');
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final file = File(p.join(directory.path, cuadernoDatabaseFileName));
    final database = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(database.close);

    await database.ensureOpen();

    expect(file.existsSync(), isTrue);
  });

  test('crear, editar y borrar una nota de texto plano', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();
    final repo = NotesRepository(database);

    final created = await repo.createNote(title: 'Compras', body: 'Leche\nPan');
    expect(created.title, 'Compras');
    expect(created.plainText, 'Leche\nPan');
    expect(created.categoryId, generalCategoryId);
    expect(created.paperColor, '#FFFFFF');
    expect(created.bodyJson, contains('Leche'));
    expect(created.types, contains('text'));

    final updated = await repo.saveNote(
      id: created.id,
      title: 'Compras',
      body: 'Leche\nPan\nHuevos',
    );
    expect(updated.plainText, contains('Huevos'));
    expect(updated.updatedAt, greaterThanOrEqualTo(created.updatedAt));

    final listed = await repo.watchNotes().first;
    expect(listed, hasLength(1));
    expect(listed.first.id, created.id);

    await repo.deleteNote(created.id);
    expect(await repo.getNote(created.id), isNull);
    expect(await repo.watchNotes().first, isEmpty);
  });

  test(
    'fuente y color de hoja se guardan y un save posterior los conserva',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.ensureOpen();
      final repo = NotesRepository(database);

      final created = await repo.createNote(
        title: 'Hoja',
        body: 'Texto',
        fontFamily: 'serif',
        paperColor: '#F4EBD8',
      );
      expect(created.fontFamily, 'serif');
      expect(created.paperColor, '#F4EBD8');

      final updated = await repo.saveNote(
        id: created.id,
        title: 'Hoja',
        body: 'Texto editado',
        fontFamily: 'mono',
        paperColor: '#DCEBDD',
      );
      expect(updated.fontFamily, 'mono');
      expect(updated.paperColor, '#DCEBDD');
      expect(updated.plainText, contains('editado'));

      final kept = await repo.saveNote(
        id: created.id,
        title: 'Hoja',
        body: 'Texto editado otra vez',
      );
      expect(kept.fontFamily, 'mono');
      expect(kept.paperColor, '#DCEBDD');
    },
  );

  test('guardar bodyJson conserva checks, tabla y plegado', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();
    final repo = NotesRepository(database);

    final table = TableNode.fromList([
      ['A1', 'B1', 'C1'],
      ['A2', 'B2', 'C2'],
      ['A3', 'B3', 'C3'],
    ]);
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          headingNode(level: 1, text: 'Acta'),
          todoListNode(checked: true, text: 'Hecho'),
          table.node,
          toggleListNode(
            text: 'Detalle',
            collapsed: true,
            children: [
              paragraphNode(text: 'Dentro 1'),
              paragraphNode(text: 'Dentro 2'),
            ],
          ),
        ],
      ),
    );

    final created = await repo.createNote(
      title: 'Rica',
      bodyJson: encodeNoteDocument(document),
    );
    expect(created.plainText, contains('A1'));
    expect(created.plainText, isNot(contains('{')));
    expect(created.types, contains('checklist'));
    expect(created.types, contains('table'));

    final byTable = await repo.searchNotes('B2');
    expect(byTable.map((note) => note.id), [created.id]);

    final loaded = hydrateNoteDocument(
      bodyJson: created.bodyJson,
      plainText: created.plainText,
    );
    expect(
      loaded.root.children
          .firstWhere((node) => node.type == TodoListBlockKeys.type)
          .attributes[TodoListBlockKeys.checked],
      isTrue,
    );
    expect(
      loaded.root.children
          .firstWhere((node) => node.type == toggleListType)
          .attributes[toggleListCollapsed],
      isTrue,
    );
  });

  test(
    'FTS encuentra tabla y título, ignora 1 carácter y olvida el borrado',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.ensureOpen();
      final repo = NotesRepository(database);

      final table = TableNode.fromList([
        ['alfa', 'beta'],
        ['gamma', 'secretoTabla'],
      ]);
      final withTable = await repo.createNote(
        title: 'Acta',
        bodyJson: encodeNoteDocument(
          Document(
            root: Node(
              type: 'page',
              children: [
                paragraphNode(text: 'cuerpo sin la clave'),
                table.node,
              ],
            ),
          ),
        ),
      );
      await repo.createNote(title: 'Viajes', body: 'Sao Paulo y Cusco');
      final titled = await repo.createNote(
        title: 'Presupuesto anual',
        body: 'Nada que ver con el título',
      );

      expect(await repo.searchNotes('s'), isEmpty);
      expect(await repo.searchNotes(''), isEmpty);

      final tableHits = await repo.searchNotes('secretoTabla');
      expect(tableHits, hasLength(1));
      expect(tableHits.single.id, withTable.id);

      final titleHits = await repo.searchNotes('Presupuesto');
      expect(titleHits, hasLength(1));
      expect(titleHits.single.id, titled.id);

      final prefixHits = await repo.searchNotes('secre');
      expect(prefixHits.map((note) => note.id), contains(withTable.id));

      await repo.deleteNote(withTable.id);
      expect(await repo.searchNotes('secretoTabla'), isEmpty);
    },
  );

  test('la búsqueda entre 200 notas responde de inmediato', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();
    final repo = NotesRepository(database);

    for (var i = 0; i < 200; i++) {
      await repo.createNote(
        title: 'Nota $i',
        body: i == 137 ? 'agujaEscondida en el cuerpo' : 'texto de relleno $i',
      );
    }

    final watch = Stopwatch()..start();
    final hits = await repo.searchNotes('agujaEscondida');
    watch.stop();

    expect(hits, hasLength(1));
    expect(hits.single.title, 'Nota 137');
    expect(watch.elapsedMilliseconds, lessThan(250));
  });

  test('cafe encuentra café porque FTS quita tildes', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await database.ensureOpen();
    final repo = NotesRepository(database);

    final created = await repo.createNote(
      title: 'Reunión',
      body: 'Tomamos café',
    );
    final hits = await repo.searchNotes('cafe');
    expect(hits.map((note) => note.id), contains(created.id));
  });
}
