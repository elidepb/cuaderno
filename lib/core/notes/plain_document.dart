/// Utilidades de lista: preview y título. El cuerpo vive en el JSON de bloques.
String previewText(String plainText, {int maxChars = 140}) {
  final collapsed = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.length <= maxChars) return collapsed;
  return '${collapsed.substring(0, maxChars).trimRight()}…';
}

String noteListTitle({required String title, required String plainText}) {
  final trimmedTitle = title.trim();
  if (trimmedTitle.isNotEmpty) return trimmedTitle;
  final firstLine = plainText
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  return firstLine;
}
