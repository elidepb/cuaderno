import '../db/attachments_repository.dart';
import '../db/notes_repository.dart';
import 'file_store.dart';

/// Quita archivos de medios que ya no tienen nota o adjunto.
Future<int> sweepOrphanMedia({
  required NotesRepository notes,
  required AttachmentsRepository attachments,
  required FileStore fileStore,
}) async {
  final living = await notes.listNotes();
  final livingIds = {for (final note in living) note.id};
  final keep = <String>{};
  for (final attachment in await attachments.listAll()) {
    keep.add(attachment.relativePath);
    if (attachment.kind == 'image' || attachment.kind == 'video') {
      keep.add(
        FileStore.thumbnailRelativePath(attachment.noteId, attachment.id),
      );
    }
  }
  return fileStore.sweepOrphanMedia(
    livingNoteIds: livingIds,
    keepRelativePaths: keep,
  );
}
