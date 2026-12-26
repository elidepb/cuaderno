import 'package:drift/drift.dart';

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 40).unique()();
  IntColumn get sortOrder => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get bodyJson => text()();
  TextColumn get plainText => text()();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get paperColor => text().withDefault(const Constant('#FFFFFF'))();
  TextColumn get fontFamily => text().withDefault(const Constant('sans'))();
  TextColumn get types => text().withDefault(const Constant('[]'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Tabla puente: una fila por tipo derivado de la nota.
class NoteTypes extends Table {
  TextColumn get noteId =>
      text().references(Notes, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => text()();

  @override
  Set<Column<Object>> get primaryKey => {noteId, type};
}

class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get noteId =>
      text().references(Notes, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  TextColumn get relativePath => text()();
  TextColumn get mime => text()();
  IntColumn get byteSize => integer()();
  IntColumn get durationMs => integer().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
