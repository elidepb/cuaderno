import 'plain_document.dart';

class HighlightedText {
  const HighlightedText({required this.text, required this.ranges});

  final String text;
  final List<HighlightRange> ranges;
}

class HighlightRange {
  const HighlightRange(this.start, this.end);

  final int start;
  final int end;
}

/// Extracto alrededor del primer término y rangos a resaltar.
HighlightedText searchExcerpt(
  String plainText,
  String query, {
  int maxChars = 140,
}) {
  final collapsed = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.isEmpty) {
    return const HighlightedText(text: '', ranges: []);
  }

  final tokens = _highlightTokens(query);
  final match = _firstMatch(collapsed, tokens);
  final start = match == null
      ? 0
      : (match.start - 24).clamp(0, collapsed.length);
  var excerpt = collapsed.substring(start);
  var prefix = start > 0 ? '…' : '';
  if (excerpt.length + prefix.length > maxChars) {
    excerpt = excerpt.substring(0, maxChars - prefix.length).trimRight();
    excerpt = '$excerpt…';
  }
  final text = '$prefix$excerpt';
  return HighlightedText(text: text, ranges: highlightRanges(text, query));
}

HighlightedText highlightedTitle({
  required String title,
  required String plainText,
  required String query,
}) {
  final text = noteListTitle(title: title, plainText: plainText);
  return HighlightedText(text: text, ranges: highlightRanges(text, query));
}

List<HighlightRange> highlightRanges(String text, String query) {
  final tokens = _highlightTokens(query);
  if (text.isEmpty || tokens.isEmpty) return const [];

  final foldedText = foldSearchText(text);
  final ranges = <HighlightRange>[];
  for (final token in tokens) {
    final foldedToken = foldSearchText(token);
    if (foldedToken.isEmpty) continue;
    var from = 0;
    while (from < foldedText.length) {
      final index = foldedText.indexOf(foldedToken, from);
      if (index < 0) break;
      ranges.add(HighlightRange(index, index + foldedToken.length));
      from = index + foldedToken.length;
    }
  }
  ranges.sort((a, b) => a.start.compareTo(b.start));
  return _mergeRanges(ranges);
}

String foldSearchText(String input) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñÁÀÄÂÃÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑ';
  const to = 'aaaaaeeeeiiiiooooouuuunAAAAAEEEEIIIIOOOOOUUUUN';
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final index = from.indexOf(char);
    buffer.write(index < 0 ? char.toLowerCase() : to[index].toLowerCase());
  }
  return buffer.toString();
}

List<String> _highlightTokens(String query) {
  return query
      .replaceAll(RegExp(r'["*:()^]'), ' ')
      .split(RegExp(r'\s+'))
      .map((token) => token.trim())
      .where((token) => token.length >= 2)
      .toList();
}

HighlightRange? _firstMatch(String text, List<String> tokens) {
  final folded = foldSearchText(text);
  HighlightRange? best;
  for (final token in tokens) {
    final foldedToken = foldSearchText(token);
    if (foldedToken.isEmpty) continue;
    final index = folded.indexOf(foldedToken);
    if (index < 0) continue;
    if (best == null || index < best.start) {
      best = HighlightRange(index, index + foldedToken.length);
    }
  }
  return best;
}

List<HighlightRange> _mergeRanges(List<HighlightRange> ranges) {
  if (ranges.isEmpty) return ranges;
  final merged = <HighlightRange>[ranges.first];
  for (final range in ranges.skip(1)) {
    final last = merged.last;
    if (range.start <= last.end) {
      merged[merged.length - 1] = HighlightRange(
        last.start,
        range.end > last.end ? range.end : last.end,
      );
    } else {
      merged.add(range);
    }
  }
  return merged;
}
