import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

class CategoryNameException implements Exception {
  const CategoryNameException(this.message);
  final String message;

  @override
  String toString() => message;
}

class CategoriesRepository {
  CategoriesRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<Category>> watchCategories() {
    return (_db.select(_db.categories)..orderBy([
          (row) => OrderingTerm.asc(row.sortOrder),
          (row) => OrderingTerm.asc(row.name),
        ]))
        .watch();
  }

  Future<List<Category>> listCategories() {
    return (_db.select(_db.categories)..orderBy([
          (row) => OrderingTerm.asc(row.sortOrder),
          (row) => OrderingTerm.asc(row.name),
        ]))
        .get();
  }

  Future<Category?> getCategory(String id) {
    return (_db.select(
      _db.categories,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  Future<Category> createCategory(String rawName) async {
    final name = _normalizeName(rawName);
    await _ensureUniqueName(name);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final maxOrder = await _db
        .customSelect(
          'SELECT COALESCE(MAX(sort_order), 0) AS m FROM categories',
        )
        .getSingle();
    final category = CategoriesCompanion.insert(
      id: _uuid.v4(),
      name: name,
      sortOrder: maxOrder.read<int>('m') + 1,
      createdAt: now,
    );
    await _db.into(_db.categories).insert(category);
    return (await getCategory(category.id.value))!;
  }

  Future<Category> renameCategory(String id, String rawName) async {
    final existing = await getCategory(id);
    if (existing == null) {
      throw const CategoryNameException('Esa categoría ya no está.');
    }
    final name = _normalizeName(rawName);
    if (name == existing.name) return existing;
    await _ensureUniqueName(name, exceptId: id);

    await _db.transaction(() async {
      await (_db.update(_db.categories)..where((row) => row.id.equals(id)))
          .write(CategoriesCompanion(name: Value(name)));
      await _db.customStatement(
        '''
        UPDATE notes_fts
        SET categoryName = ?
        WHERE noteId IN (SELECT id FROM notes WHERE category_id = ?)
        ''',
        [name, id],
      );
    });
    return (await getCategory(id))!;
  }

  /// Borra la categoría y mueve sus notas a General. General no se borra.
  Future<void> deleteCategory(String id) async {
    if (id == generalCategoryId) {
      throw const CategoryNameException('General no se puede borrar.');
    }
    final existing = await getCategory(id);
    if (existing == null) return;

    final general = await getCategory(generalCategoryId);
    final generalName = general?.name ?? generalCategoryName;

    await _db.transaction(() async {
      await _db.customStatement(
        '''
        UPDATE notes_fts
        SET categoryName = ?
        WHERE noteId IN (
          SELECT id FROM notes WHERE category_id = ?
        )
        ''',
        [generalName, id],
      );
      await (_db.update(_db.notes)..where((row) => row.categoryId.equals(id)))
          .write(const NotesCompanion(categoryId: Value(generalCategoryId)));
      await (_db.delete(
        _db.categories,
      )..where((row) => row.id.equals(id))).go();
    });
  }

  String _normalizeName(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty || name.length > 40) {
      throw const CategoryNameException(
        'El nombre debe tener entre 1 y 40 caracteres.',
      );
    }
    return name;
  }

  Future<void> _ensureUniqueName(String name, {String? exceptId}) async {
    final match = await (_db.select(
      _db.categories,
    )..where((row) => row.name.equals(name))).getSingleOrNull();
    if (match != null && match.id != exceptId) {
      throw const CategoryNameException(
        'Ya existe una categoría con ese nombre.',
      );
    }
  }
}
