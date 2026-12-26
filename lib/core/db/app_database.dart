import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../notes/note_type.dart';
import 'tables.dart';

part 'app_database.g.dart';

const cuadernoDatabaseFileName = 'cuaderno.sqlite';
const generalCategoryId = 'general';
const generalCategoryName = 'General';

@DriftDatabase(tables: [Categories, Notes, NoteTypes, Attachments])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createSearchIndex();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await customStatement('DROP TABLE IF EXISTS notes_fts');
        await _createSearchIndex();
        await rebuildSearchIndex();
      }
      if (from < 3) {
        await migrator.createTable(noteTypes);
        await rebuildNoteTypes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await seedGeneralCategory();
      await _createSearchIndex();
      await _rebuildSearchIndexIfNeeded();
      await _rebuildNoteTypesIfNeeded();
    },
  );

  Future<void> ensureOpen() async {
    await customSelect('SELECT 1').get();
    await seedGeneralCategory();
  }

  Future<void> seedGeneralCategory() async {
    final existing = await (select(
      categories,
    )..where((row) => row.id.equals(generalCategoryId))).getSingleOrNull();
    if (existing != null) return;

    await into(categories).insert(
      CategoriesCompanion.insert(
        id: generalCategoryId,
        name: generalCategoryName,
        sortOrder: 0,
        createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
      ),
    );
  }

  /// FTS5 con `unicode61` y `remove_diacritics 1`: «cafe» encuentra «café».
  Future<void> _createSearchIndex() async {
    await customStatement('''
CREATE VIRTUAL TABLE IF NOT EXISTS notes_fts USING fts5(
  noteId UNINDEXED,
  title,
  plainText,
  categoryName,
  tokenize = 'unicode61 remove_diacritics 1'
);
''');
  }

  Future<void> rebuildSearchIndex() async {
    await customStatement('DELETE FROM notes_fts');
    await customStatement('''
INSERT INTO notes_fts(noteId, title, plainText, categoryName)
SELECT n.id, n.title, n.plain_text, c.name
FROM notes n
JOIN categories c ON c.id = n.category_id
WHERE n.deleted_at IS NULL
''');
  }

  Future<void> _rebuildSearchIndexIfNeeded() async {
    final notesCount = await customSelect(
      'SELECT COUNT(*) AS c FROM notes WHERE deleted_at IS NULL',
    ).getSingle();
    final ftsCount = await customSelect(
      'SELECT COUNT(*) AS c FROM notes_fts',
    ).getSingle();
    if (notesCount.read<int>('c') != ftsCount.read<int>('c')) {
      await rebuildSearchIndex();
    }
  }

  Future<void> rebuildNoteTypes() async {
    await customStatement('DELETE FROM note_types');
    final rows = await customSelect(
      'SELECT id, types FROM notes WHERE deleted_at IS NULL',
    ).get();
    for (final row in rows) {
      final id = row.read<String>('id');
      final types = parseNoteTypesJson(row.read<String>('types'));
      for (final type in types) {
        await customStatement(
          'INSERT OR IGNORE INTO note_types(note_id, type) VALUES (?, ?)',
          [id, type],
        );
      }
    }
  }

  Future<void> _rebuildNoteTypesIfNeeded() async {
    final table = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'note_types'",
    ).get();
    if (table.isEmpty) {
      await customStatement('''
CREATE TABLE IF NOT EXISTS note_types (
  note_id TEXT NOT NULL REFERENCES notes (id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  PRIMARY KEY (note_id, type)
);
''');
    }

    final notesCount = await customSelect(
      'SELECT COUNT(*) AS c FROM notes WHERE deleted_at IS NULL',
    ).getSingle();
    final typedNotes = await customSelect(
      'SELECT COUNT(DISTINCT note_id) AS c FROM note_types',
    ).getSingle();
    if (notesCount.read<int>('c') != typedNotes.read<int>('c')) {
      await rebuildNoteTypes();
    }
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final documents = await getApplicationDocumentsDirectory();
    final file = File(p.join(documents.path, cuadernoDatabaseFileName));
    sqlite3.tempDirectory = (await getTemporaryDirectory()).path;
    return NativeDatabase.createInBackground(file);
  });
}
