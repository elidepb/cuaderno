final httpUrlPattern = RegExp(r'https?://[^\s<>]+', caseSensitive: false);

class DetectedUrl {
  const DetectedUrl({
    required this.start,
    required this.end,
    required this.href,
  });

  final int start;
  final int end;
  final String href;
}

/// Encuentra `http://` y `https://` y recorta puntuación final.
List<DetectedUrl> findHttpUrls(String text) {
  final matches = <DetectedUrl>[];
  for (final match in httpUrlPattern.allMatches(text)) {
    final raw = match.group(0)!;
    final href = normalizeHttpUrl(trimUrlPunctuation(raw));
    if (href.length < 'http://x'.length) continue;
    matches.add(
      DetectedUrl(
        start: match.start,
        end: match.start + trimUrlPunctuation(raw).length,
        href: href,
      ),
    );
  }
  return matches;
}

/// Deja el esquema y el host en minúsculas para poder abrir el enlace.
String normalizeHttpUrl(String raw) {
  final trimmed = raw.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.scheme.isEmpty) return trimmed;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return trimmed;
  if (uri.host.isEmpty) {
    return '$scheme${trimmed.substring(uri.scheme.length)}';
  }
  return uri.replace(scheme: scheme, host: uri.host.toLowerCase()).toString();
}

bool textContainsHttpUrl(String text) => findHttpUrls(text).isNotEmpty;

String trimUrlPunctuation(String raw) {
  var href = raw;
  while (href.isNotEmpty &&
      _trailingUrlPunctuation.contains(href[href.length - 1])) {
    href = href.substring(0, href.length - 1);
  }
  return href;
}

const _trailingUrlPunctuation = '.,;:!?)]}>\'"';
