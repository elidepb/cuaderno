/// Convierte lo que escribe el usuario en una consulta FTS5 con prefijo.
///
/// 0 o 1 carácter útil: no hay consulta. Cada palabra queda como `"token"*`.
String? ftsPrefixQuery(String raw) {
  final tokens = ftsQueryTokens(raw);
  if (tokens.isEmpty) return null;
  final useful = tokens.join();
  if (useful.length < 2) return null;
  return tokens.map((token) => '"$token"*').join(' ');
}

List<String> ftsQueryTokens(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'["*:()^]'), ' ');
  return cleaned
      .split(RegExp(r'\s+'))
      .map((token) => token.trim())
      .where((token) => token.isNotEmpty)
      .toList();
}
