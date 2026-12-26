/// Nombre de archivo de exportación: título saneado + fecha `YYYYMMDD`.
String exportFileName({
  required String title,
  required int updatedAt,
  required String extension,
  int? part,
  int? partCount,
}) {
  final stamp = exportDateStamp(updatedAt);
  final base = '${sanitizeExportTitle(title)}-$stamp';
  final suffix = _partSuffix(part: part, partCount: partCount);
  final ext = extension.startsWith('.') ? extension.substring(1) : extension;
  return '$base$suffix.$ext';
}

String sanitizeExportTitle(String title) {
  final trimmed = title.trim();
  if (trimmed.isEmpty) return 'nota';

  final buffer = StringBuffer();
  for (final rune in trimmed.runes) {
    final char = String.fromCharCode(rune);
    if (_invalidFileChars.contains(char) || char.trim().isEmpty) {
      buffer.write('-');
    } else {
      buffer.write(char.toLowerCase());
    }
  }

  var value = buffer.toString().replaceAll(RegExp(r'-{2,}'), '-');
  value = value.replaceAll(RegExp(r'^-+|-+$'), '');
  return value.isEmpty ? 'nota' : value;
}

String exportDateStamp(int epochMs) {
  final local = DateTime.fromMillisecondsSinceEpoch(
    epochMs,
    isUtc: true,
  ).toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}$month$day';
}

String formatExportDate(int epochMs) {
  final local = DateTime.fromMillisecondsSinceEpoch(
    epochMs,
    isUtc: true,
  ).toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}

String _partSuffix({int? part, int? partCount}) {
  if (part == null || partCount == null || partCount <= 1) return '';
  return '-${part.toString().padLeft(2, '0')}';
}

const _invalidFileChars = r'/\*?:"<>|';
