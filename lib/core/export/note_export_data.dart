import 'package:appflowy_editor/appflowy_editor.dart';

import '../db/app_database.dart';
import '../notes/block_codec.dart';
import '../theme/note_fonts.dart';
import '../theme/paper_palette.dart';

/// Instantánea de una nota lista para exportar. No escribe en SQLite.
class NoteExportData {
  const NoteExportData({
    required this.title,
    required this.bodyJson,
    required this.plainText,
    required this.fontFamily,
    required this.paperColor,
    required this.updatedAt,
    this.noteId,
  });

  factory NoteExportData.fromNote(Note note) {
    return NoteExportData(
      noteId: note.id,
      title: note.title,
      bodyJson: note.bodyJson,
      plainText: note.plainText,
      fontFamily: NoteFonts.byKey(note.fontFamily).key,
      paperColor: normalizePaperHex(note.paperColor),
      updatedAt: note.updatedAt,
    );
  }

  final String? noteId;
  final String title;
  final String bodyJson;
  final String plainText;
  final String fontFamily;
  final String paperColor;
  final int updatedAt;

  Document get document =>
      hydrateNoteDocument(bodyJson: bodyJson, plainText: plainText);
}
