import 'dart:convert';

import '../../l10n/es.dart';

/// Tipos derivados que se pueden filtrar. Imagen, audio, video y URL
/// quedan activos: si aún no hay notas de ese tipo, la lista sale vacía.
abstract final class NoteTypeKeys {
  static const text = 'text';
  static const checklist = 'checklist';
  static const table = 'table';
  static const image = 'image';
  static const audio = 'audio';
  static const video = 'video';
  static const url = 'url';

  static const all = <String>[text, checklist, table, image, audio, video, url];

  static String label(String type) {
    return switch (type) {
      text => Es.typeText,
      checklist => Es.typeChecklist,
      table => Es.typeTable,
      image => Es.typeImage,
      audio => Es.typeAudio,
      video => Es.typeVideo,
      url => Es.typeUrl,
      _ => type,
    };
  }
}

List<String> parseNoteTypesJson(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return [
        for (final item in decoded)
          if (item is String && item.isNotEmpty) item,
      ];
    }
  } catch (_) {
    // Un JSON ilegible se trata como nota de texto.
  }
  return const [NoteTypeKeys.text];
}
