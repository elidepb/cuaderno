import 'package:appflowy_editor/appflowy_editor.dart';

import '../../core/notes/url_detect.dart';

/// Marca como enlace los `http://` y `https://` del documento.
/// Si la URL crece o cambia, actualiza el `href` al texto actual.
/// Devuelve `true` si aplicó algún cambio.
Future<bool> linkifyEditorDocument(EditorState editorState) async {
  final transaction = editorState.transaction;
  var changed = false;

  void walk(Node node) {
    final delta = node.delta;
    if (delta != null) {
      final text = delta.toPlainText();
      final matches = findHttpUrls(text);
      if (!_linkStateMatches(delta, matches, text.length)) {
        if (text.isNotEmpty) {
          transaction.formatText(node, 0, text.length, {
            AppFlowyRichTextKeys.href: null,
          });
        }
        for (final match in matches) {
          transaction.formatText(node, match.start, match.end - match.start, {
            AppFlowyRichTextKeys.href: match.href,
          });
        }
        changed = true;
      }
    }
    for (final child in node.children) {
      walk(child);
    }
  }

  walk(editorState.document.root);
  if (!changed) return false;
  await editorState.apply(
    transaction,
    isRemote: true,
    withUpdateSelection: false,
  );
  return true;
}

bool _linkStateMatches(Delta delta, List<DetectedUrl> matches, int textLength) {
  final expected = List<String?>.filled(textLength, null);
  for (final match in matches) {
    for (var i = match.start; i < match.end && i < textLength; i++) {
      expected[i] = match.href;
    }
  }

  var offset = 0;
  for (final op in delta) {
    if (op is! TextInsert) {
      offset += op.length;
      continue;
    }
    final href = op.attributes?[AppFlowyRichTextKeys.href];
    final current = href is String ? href : null;
    for (var i = 0; i < op.length; i++) {
      final index = offset + i;
      if (index >= textLength) return false;
      if (current != expected[index]) return false;
    }
    offset += op.length;
  }
  return offset == textLength;
}
