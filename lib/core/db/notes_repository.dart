import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../media/file_store.dart';
import '../notes/block_codec.dart';
import '../notes/note_type.dart';
import '../notes/write_queue.dart';
import '../organize/note_list_query.dart';
import '../search/fts_query.dart';
import '../theme/note_fonts.dart';
import '../theme/paper_palette.dart';
import 'app_database.dart';
import 'attachments_repository.dart';

class NotesRepository {
  NotesRepository(
    this._db, {
    NoteWriteQueue? queue,
    Uuid? uuid,
    this._fileStore,
    AttachmentsRepository? attachments,
  }) : _queue = queue ?? NoteWriteQueue(),
       _uuid = uuid ?? const Uuid(),
       _attachments = attachments ?? AttachmentsRepository(_db);

  final AppDatabase _db;
  final NoteWriteQueue _queue;
  final Uuid _uuid;
  final FileStore? _fileStore;
  final AttachmentsRepository _attachments;

  Stream<List<Note>> watchNotes([NoteListQuery query = const NoteListQuery()]) {
    return _filteredNotesQuery(query).watch();
  }

  Future<List<Note>> listNotes([NoteListQuery query = const NoteListQuery()]) {
    return _filteredNotesQuery(query).get();
  }

  SimpleSelectStatement<$NotesTable, Note> _filteredNotesQuery(
    NoteListQuery query,
  ) {
    final statement = _db.select(_db.notes)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);

    final categoryId = query.categoryId;
    if (categoryId != null) {
      statement.where((row) => row.categoryId.equals(categoryId));
    }

    final paperColor = query.paperColor;
    if (paperColor != null) {
      statement.where(
        (row) => row.paperColor.equals(normalizePaperHex(paperColor)),
      );
    }

    final type = query.type;
    if (type != null) {
      statement.where(
        (row) => existsQuery(
          _db.select(_db.noteTypes)..where(
            (typeRow) =>
                typeRow.noteId.equalsExp(row.id) & typeRow.type.equals(type),
          ),
        ),
      );
    }

    return statement;
  }

  Future<Note?> getNote(String id) {
    return (_db.select(
      _db.notes,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  /// Busca título y cuerpo. Menos de 2 caracteres: lista vacía, sin consultar.
  Future<List<Note>> searchNotes(String raw) async {
    final match = ftsPrefixQuery(raw);
    if (match == null) return const [];

    final rows = await _db
        .customSelect(
          '''
      SELECT n.*
      FROM notes_fts
      INNER JOIN notes n ON n.id = notes_fts.noteId
      WHERE notes_fts MATCH ? AND n.deleted_at IS NULL
      ORDER BY bm25(notes_fts, 0.0, 8.0, 1.0, 0.3)
      ''',
          variables: [Variable.withString(match)],
          readsFrom: {_db.notes},
        )
        .get();

    return [for (final row in rows) _db.notes.map(row.data)];
  }

  Future<Note> createNote({
    String title = '',
    String body = '',
    String? bodyJson,
    String fontFamily = 'sans',
    String paperColor = '#FFFFFF',
    String categoryId = generalCategoryId,
  }) {
    final id = _uuid.v4();
    return _queue.enqueue(
      id,
      () => _insert(
        id: id,
        title: title,
        body: body,
        bodyJson: bodyJson,
        fontFamily: NoteFonts.byKey(fontFamily).key,
        paperColor: normalizePaperHex(paperColor),
        categoryId: categoryId,
      ),
    );
  }

  Future<Note> saveNote({
    required String id,
    required String title,
    String body = '',
    String? bodyJson,
    String? fontFamily,
    String? paperColor,
    String? categoryId,
  }) {
    return _queue.enqueue(id, () async {
      final existing = await getNote(id);
      if (existing == null) {
        return _insert(
          id: id,
          title: title,
          body: body,
          bodyJson: bodyJson,
          fontFamily: NoteFonts.byKey(fontFamily).key,
          paperColor: normalizePaperHex(paperColor ?? PaperPalette.whiteHex),
          categoryId: categoryId ?? generalCategoryId,
        );
      }
      return _update(
        existing: existing,
        title: title,
        body: body,
        bodyJson: bodyJson,
        fontFamily: fontFamily == null ? null : NoteFonts.byKey(fontFamily).key,
        paperColor: paperColor == null ? null : normalizePaperHex(paperColor),
        categoryId: categoryId,
      );
    });
  }

  Future<Note> setNoteCategory(String id, String categoryId) {
    return _queue.enqueue(id, () async {
      final existing = await getNote(id);
      if (existing == null) {
        throw StateError('La nota ya no está en el cuaderno.');
      }
      final category = await (_db.select(
        _db.categories,
      )..where((row) => row.id.equals(categoryId))).getSingleOrNull();
      if (category == null) {
        throw StateError('Esa categoría ya no está.');
      }
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await _db.transaction(() async {
        await (_db.update(_db.notes)..where((row) => row.id.equals(id))).write(
          NotesCompanion(categoryId: Value(categoryId), updatedAt: Value(now)),
        );
        await _upsertFts(
          id: id,
          title: existing.title,
          plainText: existing.plainText,
          categoryName: category.name,
        );
      });
      return (await getNote(id))!;
    });
  }

  Future<void> deleteNote(String id) {
    return _queue.enqueue(id, () async {
      await _deleteNoteRows(id);
      await _fileStore?.deleteNoteMedia(id);
    });
  }

  /// Quita la nota de la base y deja los archivos para un deshacer inmediato.
  Future<DeletedNoteSnapshot?> deleteNoteForUndo(String id) {
    return _queue.enqueue(id, () async {
      final note = await getNote(id);
      if (note == null) return null;
      final attachments = await _attachments.listForNote(id);
      await _deleteNoteRows(id);
      return DeletedNoteSnapshot(note: note, attachments: attachments);
    });
  }

  Future<void> restoreDeletedNote(DeletedNoteSnapshot snapshot) {
    final id = snapshot.note.id;
    return _queue.enqueue(id, () async {
      if (await getNote(id) != null) return;
      await _db.seedGeneralCategory();
      final categoryId = await _resolveCategoryId(snapshot.note.categoryId);
      await _db.transaction(() async {
        await _db
            .into(_db.notes)
            .insert(
              snapshot.note
                  .toCompanion(false)
                  .copyWith(
                    categoryId: Value(categoryId),
                    deletedAt: const Value(null),
                  ),
            );
        await _replaceNoteTypes(id, parseNoteTypesJson(snapshot.note.types));
        for (final attachment in snapshot.attachments) {
          await _attachments.restoreAttachment(attachment);
        }
        await _upsertFts(
          id: id,
          title: snapshot.note.title,
          plainText: snapshot.note.plainText,
          categoryName: await _categoryName(categoryId),
        );
      });
    });
  }

  Future<void> purgeDeletedNoteMedia(String id) {
    return _fileStore?.deleteNoteMedia(id) ?? Future<void>.value();
  }

  Future<void> _deleteNoteRows(String id) async {
    await _db.transaction(() async {
      await _attachments.deleteForNote(id);
      await (_db.delete(
        _db.noteTypes,
      )..where((row) => row.noteId.equals(id))).go();
      await (_db.delete(_db.notes)..where((row) => row.id.equals(id))).go();
      await _db.customStatement('DELETE FROM notes_fts WHERE noteId = ?', [id]);
    });
  }

  Future<Note> _insert({
    required String id,
    required String title,
    required String body,
    String? bodyJson,
    required String fontFamily,
    required String paperColor,
    required String categoryId,
  }) async {
    await _db.seedGeneralCategory();
    final resolvedCategoryId = await _resolveCategoryId(categoryId);
    final payload = _payload(body: body, bodyJson: bodyJson);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final note = NotesCompanion.insert(
      id: id,
      title: Value(title),
      bodyJson: payload.bodyJson,
      plainText: payload.plainText,
      categoryId: resolvedCategoryId,
      paperColor: Value(paperColor),
      fontFamily: Value(fontFamily),
      types: Value(payload.typesJson),
      createdAt: now,
      updatedAt: now,
    );

    await _db.transaction(() async {
      await _db.into(_db.notes).insert(note);
      await _replaceNoteTypes(id, payload.types);
      await _upsertFts(
        id: id,
        title: title,
        plainText: payload.plainText,
        categoryName: await _categoryName(resolvedCategoryId),
      );
    });
    await syncAttachments(id, payload.document);

    return (await getNote(id))!;
  }

  Future<Note> _update({
    required Note existing,
    required String title,
    required String body,
    String? bodyJson,
    String? fontFamily,
    String? paperColor,
    String? categoryId,
  }) async {
    final payload = _payload(body: body, bodyJson: bodyJson);
    final resolvedCategoryId = categoryId == null
        ? existing.categoryId
        : await _resolveCategoryId(categoryId);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.transaction(() async {
      await (_db.update(
        _db.notes,
      )..where((row) => row.id.equals(existing.id))).write(
        NotesCompanion(
          title: Value(title),
          bodyJson: Value(payload.bodyJson),
          plainText: Value(payload.plainText),
          types: Value(payload.typesJson),
          fontFamily: fontFamily == null
              ? const Value.absent()
              : Value(fontFamily),
          paperColor: paperColor == null
              ? const Value.absent()
              : Value(paperColor),
          categoryId: categoryId == null
              ? const Value.absent()
              : Value(resolvedCategoryId),
          updatedAt: Value(now),
        ),
      );
      await _replaceNoteTypes(existing.id, payload.types);
      await _upsertFts(
        id: existing.id,
        title: title,
        plainText: payload.plainText,
        categoryName: await _categoryName(resolvedCategoryId),
      );
    });
    await syncAttachments(existing.id, payload.document);
    return (await getNote(existing.id))!;
  }

  Future<void> syncAttachments(String noteId, Document document) async {
    final keep = collectAttachmentIds(document);
    final existing = await _attachments.listForNote(noteId);
    for (final attachment in existing) {
      if (keep.contains(attachment.id)) continue;
      await _attachments.deleteAttachment(attachment.id);
      await _fileStore?.deleteAttachmentFiles(
        noteId: noteId,
        attachmentId: attachment.id,
      );
    }
  }

  _NotePayload _payload({required String body, String? bodyJson}) {
    final document = hydrateNoteDocument(
      bodyJson: bodyJson ?? plainBodyToDocumentJson(body),
      plainText: body,
    );
    return _NotePayload(
      document: document,
      bodyJson: encodeNoteDocument(document),
      plainText: documentToPlainText(document),
      types: deriveNoteTypes(document),
      typesJson: deriveNoteTypesJson(document),
    );
  }

  Future<void> _replaceNoteTypes(String noteId, List<String> types) async {
    await (_db.delete(
      _db.noteTypes,
    )..where((row) => row.noteId.equals(noteId))).go();
    final unique = types.isEmpty ? const [NoteTypeKeys.text] : types.toSet();
    for (final type in unique) {
      await _db
          .into(_db.noteTypes)
          .insert(NoteTypesCompanion.insert(noteId: noteId, type: type));
    }
  }

  Future<void> _upsertFts({
    required String id,
    required String title,
    required String plainText,
    required String categoryName,
  }) async {
    await _db.customStatement('DELETE FROM notes_fts WHERE noteId = ?', [id]);
    await _db.customStatement(
      'INSERT INTO notes_fts(noteId, title, plainText, categoryName) VALUES (?, ?, ?, ?)',
      [id, title, plainText, categoryName],
    );
  }

  Future<String> _resolveCategoryId(String categoryId) async {
    final existing = await (_db.select(
      _db.categories,
    )..where((row) => row.id.equals(categoryId))).getSingleOrNull();
    return existing?.id ?? generalCategoryId;
  }

  Future<String> _categoryName(String categoryId) async {
    final existing = await (_db.select(
      _db.categories,
    )..where((row) => row.id.equals(categoryId))).getSingleOrNull();
    return existing?.name ?? generalCategoryName;
  }
}

class DeletedNoteSnapshot {
  const DeletedNoteSnapshot({required this.note, required this.attachments});

  final Note note;
  final List<Attachment> attachments;
}

class _NotePayload {
  const _NotePayload({
    required this.document,
    required this.bodyJson,
    required this.plainText,
    required this.types,
    required this.typesJson,
  });

  final Document document;
  final String bodyJson;
  final String plainText;
  final List<String> types;
  final String typesJson;
}
