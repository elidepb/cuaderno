import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/core/db/app_database.dart';
import 'package:cuaderno/core/db/categories_repository.dart';
import 'package:cuaderno/core/db/notes_repository.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:cuaderno/core/organize/note_list_query.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late NotesRepository notes;
  late CategoriesRepository categories;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.ensureOpen();
    notes = NotesRepository(database);
    categories = CategoriesRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('crear Trabajo, asignarla y filtrar deja solo esas notas', () async {
    final work = await categories.createCategory('Trabajo');
    final assigned = await notes.createNote(title: 'Informe', body: 'Cifras');
    final other = await notes.createNote(title: 'Casa', body: 'Leche');
    await notes.setNoteCategory(assigned.id, work.id);

    final filtered = await notes.listNotes(NoteListQuery(categoryId: work.id));
    expect(filtered.map((note) => note.id), [assigned.id]);
    expect(filtered.single.categoryId, work.id);

    final all = await notes.listNotes();
    expect(all.map((note) => note.id), containsAll([assigned.id, other.id]));
  });

  test('filtrar por hoja crema deja solo esa nota', () async {
    final cream = await notes.createNote(
      title: 'Crema',
      body: 'Una',
      paperColor: '#F4EBD8',
    );
    await notes.createNote(
      title: 'Blanca',
      body: 'Otra',
      paperColor: '#FFFFFF',
    );

    final filtered = await notes.listNotes(
      const NoteListQuery(paperColor: '#F4EBD8'),
    );
    expect(filtered, hasLength(1));
    expect(filtered.single.id, cream.id);
    expect(filtered.single.paperColor, '#F4EBD8');
  });

  test(
    'una nota con checklist y tabla aparece en ambos filtros de tipo',
    () async {
      final document = Document(
        root: Node(
          type: 'page',
          children: [
            paragraphNode(text: 'Acta mixta'),
            todoListNode(checked: false, text: 'Revisar'),
            TableNode.fromList([
              ['A1', 'B1'],
              ['A2', 'B2'],
            ]).node,
          ],
        ),
      );
      final mixed = await notes.createNote(
        title: 'Mixta',
        bodyJson: encodeNoteDocument(document),
      );
      await notes.createNote(title: 'Solo texto', body: 'Nada más');

      final byChecklist = await notes.listNotes(
        const NoteListQuery(type: 'checklist'),
      );
      final byTable = await notes.listNotes(const NoteListQuery(type: 'table'));
      final byImage = await notes.listNotes(const NoteListQuery(type: 'image'));

      expect(byChecklist.map((note) => note.id), [mixed.id]);
      expect(byTable.map((note) => note.id), [mixed.id]);
      expect(byImage, isEmpty);

      final types = await database
          .customSelect(
            'SELECT type FROM note_types WHERE note_id = ? ORDER BY type',
            variables: [Variable.withString(mixed.id)],
          )
          .get();
      expect(
        types.map((row) => row.read<String>('type')).toSet(),
        containsAll(['checklist', 'table', 'text']),
      );
    },
  );

  test('borrar Trabajo mueve sus notas a General', () async {
    final work = await categories.createCategory('Trabajo');
    final note = await notes.createNote(
      title: 'Pendiente',
      body: 'Mover',
      categoryId: work.id,
    );

    await categories.deleteCategory(work.id);

    final moved = await notes.getNote(note.id);
    expect(moved?.categoryId, generalCategoryId);
    expect(await categories.getCategory(work.id), isNull);

    final named = await database
        .customSelect(
          'SELECT categoryName FROM notes_fts WHERE noteId = ?',
          variables: [Variable.withString(note.id)],
        )
        .getSingle();
    expect(named.read<String>('categoryName'), generalCategoryName);
  });

  test('quitar filtros equivale a listar todo', () async {
    await notes.createNote(title: 'Uno', body: 'A', paperColor: '#F4EBD8');
    await notes.createNote(title: 'Dos', body: 'B');

    final filtered = await notes.listNotes(
      const NoteListQuery(paperColor: '#F4EBD8'),
    );
    expect(filtered, hasLength(1));

    final restored = await notes.listNotes(const NoteListQuery().cleared());
    expect(restored, hasLength(2));
  });

  test('los filtros de categoría, color y tipo se combinan', () async {
    final work = await categories.createCategory('Trabajo');
    final match = await notes.createNote(
      title: 'Match',
      bodyJson: encodeNoteDocument(
        Document(
          root: Node(
            type: 'page',
            children: [todoListNode(checked: false, text: 'Hacer')],
          ),
        ),
      ),
      paperColor: '#F4EBD8',
      categoryId: work.id,
    );
    await notes.createNote(
      title: 'Otra crema',
      body: 'Texto',
      paperColor: '#F4EBD8',
      categoryId: work.id,
    );

    final filtered = await notes.listNotes(
      NoteListQuery(
        categoryId: work.id,
        paperColor: '#F4EBD8',
        type: 'checklist',
      ),
    );
    expect(filtered.map((note) => note.id), [match.id]);
  });
}
