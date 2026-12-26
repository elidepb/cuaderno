import 'package:drift/drift.dart';

import 'app_database.dart';

class AttachmentsRepository {
  AttachmentsRepository(this._db);

  final AppDatabase _db;

  Future<void> insertImage({
    required String id,
    required String noteId,
    required String relativePath,
    required int byteSize,
    required int width,
    required int height,
  }) {
    return _db
        .into(_db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            id: id,
            noteId: noteId,
            kind: 'image',
            relativePath: relativePath,
            mime: 'image/jpeg',
            byteSize: byteSize,
            width: Value(width),
            height: Value(height),
            createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> insertAudio({
    required String id,
    required String noteId,
    required String relativePath,
    required int byteSize,
    required int durationMs,
  }) {
    return _db
        .into(_db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            id: id,
            noteId: noteId,
            kind: 'audio',
            relativePath: relativePath,
            mime: 'audio/mp4',
            byteSize: byteSize,
            durationMs: Value(durationMs),
            createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> insertVideo({
    required String id,
    required String noteId,
    required String relativePath,
    required String mime,
    required int byteSize,
    required int durationMs,
    int? width,
    int? height,
  }) {
    return _db
        .into(_db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            id: id,
            noteId: noteId,
            kind: 'video',
            relativePath: relativePath,
            mime: mime,
            byteSize: byteSize,
            durationMs: Value(durationMs),
            width: Value(width),
            height: Value(height),
            createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
  }

  Future<Attachment?> getAttachment(String id) {
    return (_db.select(
      _db.attachments,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  Future<List<Attachment>> listForNote(String noteId) {
    return (_db.select(
      _db.attachments,
    )..where((row) => row.noteId.equals(noteId))).get();
  }

  Future<List<Attachment>> listAll() {
    return _db.select(_db.attachments).get();
  }

  Future<void> restoreAttachment(Attachment attachment) {
    return _db.into(_db.attachments).insert(attachment.toCompanion(false));
  }

  Future<void> deleteAttachment(String id) {
    return (_db.delete(
      _db.attachments,
    )..where((row) => row.id.equals(id))).go();
  }

  Future<void> deleteForNote(String noteId) {
    return (_db.delete(
      _db.attachments,
    )..where((row) => row.noteId.equals(noteId))).go();
  }
}
