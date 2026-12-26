import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';

import '../media/media_duration.dart';
import 'plain_document.dart';
import 'url_detect.dart';

const toggleListType = 'toggle_list';
const toggleListCollapsed = 'collapsed';
const imageAttachmentIdKey = 'attachmentId';
const audioBlockType = 'audio';
const videoBlockType = 'video';
const mediaDurationMsKey = 'durationMs';

/// Documento en blanco: un párrafo vacío, listo para AppFlowy.
Document blankNoteDocument() => Document.blank(withInitialText: true);

String blankNoteDocumentJson() => jsonEncode(blankNoteDocument().toJson());

Document documentFromPlainText(String body) {
  final lines = body.split('\n');
  return Document(
    root: Node(
      type: 'page',
      children: [for (final line in lines) paragraphNode(text: line)],
    ),
  );
}

String plainBodyToDocumentJson(String body) {
  return jsonEncode(documentFromPlainText(body).toJson());
}

Document hydrateNoteDocument({
  required String bodyJson,
  required String plainText,
}) {
  try {
    final decoded = jsonDecode(bodyJson);
    if (decoded is Map) {
      final map = _asJsonMap(decoded);
      if (map['document'] is Map) {
        final document = Document.fromJson(_splitParagraphNewlines(map));
        if (document.root.children.isNotEmpty) {
          return document;
        }
      }
    }
  } catch (_) {
    // Si el JSON no se puede leer, se reconstruye desde el texto plano.
  }
  if (plainText.isEmpty) return blankNoteDocument();
  return documentFromPlainText(plainText);
}

String encodeNoteDocument(Document document) => jsonEncode(document.toJson());

String documentToPlainText(Document document) {
  final lines = <String>[];
  _collectPlainText(document.root, lines);
  return lines.join('\n');
}

String documentJsonToPlainText(String bodyJson, {String fallback = ''}) {
  try {
    return documentToPlainText(
      hydrateNoteDocument(bodyJson: bodyJson, plainText: fallback),
    );
  } catch (_) {
    return fallback;
  }
}

List<String> deriveNoteTypes(Document document) {
  final types = <String>{};
  _collectTypes(document.root, types);
  if (types.isEmpty) types.add('text');
  final ordered = types.toList()..sort();
  return ordered;
}

String deriveNoteTypesJson(Document document) =>
    jsonEncode(deriveNoteTypes(document));

bool documentIsBlank(Document document) {
  if (documentToPlainText(document).trim().isNotEmpty) return false;
  final types = deriveNoteTypes(document);
  if (types.contains('image') ||
      types.contains('audio') ||
      types.contains('video') ||
      types.contains('url')) {
    return false;
  }
  return types.length == 1 && types.first == 'text' && document.isEmpty;
}

/// Tabla, plegable, imagen, audio o video al final: hace falta un párrafo para seguir escribiendo.
bool documentNeedsTrailingParagraph(Document document) {
  final last = document.root.children.lastOrNull;
  if (last == null) return true;
  return last.type == TableBlockKeys.type ||
      last.type == toggleListType ||
      last.type == ImageBlockKeys.type ||
      last.type == audioBlockType ||
      last.type == videoBlockType;
}

Node localImageNode({required String attachmentId}) {
  return Node(
    type: ImageBlockKeys.type,
    attributes: {
      imageAttachmentIdKey: attachmentId,
      ImageBlockKeys.align: 'center',
    },
  );
}

Set<String> collectAttachmentIds(Document document) {
  final ids = <String>{};
  _collectAttachmentIds(document.root, ids);
  return ids;
}

Node toggleListNode({
  String? text,
  Delta? delta,
  bool collapsed = false,
  Iterable<Node>? children,
}) {
  return Node(
    type: toggleListType,
    attributes: {
      toggleListCollapsed: collapsed,
      blockComponentDelta: (delta ?? (Delta()..insert(text ?? ''))).toJson(),
    },
    children: children ?? [paragraphNode()],
  );
}

void _collectPlainText(Node node, List<String> lines) {
  if (node.type == TableBlockKeys.type) {
    for (final cell in node.children) {
      final cellLines = <String>[];
      for (final child in cell.children) {
        _collectPlainText(child, cellLines);
      }
      final cellText = cellLines.join(' ').trim();
      if (cellText.isNotEmpty) lines.add(cellText);
    }
    return;
  }

  if (node.type == audioBlockType) {
    lines.add(audioPlainLabel(node.attributes[mediaDurationMsKey] as int?));
  } else if (node.type == videoBlockType) {
    lines.add(videoPlainLabel(node.attributes[mediaDurationMsKey] as int?));
  }

  final delta = node.delta;
  if (delta != null) {
    final text = delta.toPlainText();
    if (text.isNotEmpty) lines.add(text);
  }

  for (final child in node.children) {
    _collectPlainText(child, lines);
  }
}

void _collectTypes(Node node, Set<String> types) {
  switch (node.type) {
    case ParagraphBlockKeys.type:
    case HeadingBlockKeys.type:
    case BulletedListBlockKeys.type:
    case NumberedListBlockKeys.type:
    case toggleListType:
      types.add('text');
    case TodoListBlockKeys.type:
      types.add('checklist');
    case TableBlockKeys.type:
      types.add('table');
    case ImageBlockKeys.type:
      types.add('image');
    case audioBlockType:
      types.add('audio');
    case videoBlockType:
      types.add('video');
  }

  final delta = node.delta;
  if (delta != null) {
    if (textContainsHttpUrl(delta.toPlainText())) {
      types.add('url');
    } else {
      for (final op in delta) {
        if (op is TextInsert &&
            op.attributes?[AppFlowyRichTextKeys.href] is String) {
          types.add('url');
          break;
        }
      }
    }
  }

  for (final child in node.children) {
    _collectTypes(child, types);
  }
}

void _collectAttachmentIds(Node node, Set<String> ids) {
  final id = node.attributes[imageAttachmentIdKey];
  if (id is String && id.isNotEmpty) ids.add(id);
  for (final child in node.children) {
    _collectAttachmentIds(child, ids);
  }
}

Map<String, dynamic> _splitParagraphNewlines(Map<String, dynamic> json) {
  final document = _asJsonMap(json['document'] as Map);
  final children = document['children'];
  if (children is! List) return json;

  final rewritten = <dynamic>[];
  for (final child in children) {
    if (child is! Map) {
      rewritten.add(child);
      continue;
    }
    rewritten.addAll(_splitNodeNewlines(_asJsonMap(child)));
  }

  return {
    ...json,
    'document': {...document, 'children': rewritten},
  };
}

List<Map<String, dynamic>> _splitNodeNewlines(Map<String, dynamic> node) {
  final type = node['type'];
  final data = node['data'];
  if (type != ParagraphBlockKeys.type || data is! Map) {
    return [node];
  }

  final delta = data['delta'];
  if (delta is! List || delta.length != 1) return [node];
  final op = delta.first;
  if (op is! Map || op['insert'] is! String) return [node];
  final text = op['insert'] as String;
  if (!text.contains('\n')) return [node];

  return [
    for (final line in text.split('\n'))
      {
        'type': ParagraphBlockKeys.type,
        'data': {
          'delta': [
            {'insert': line},
          ],
        },
      },
  ];
}

Map<String, dynamic> _asJsonMap(Map<dynamic, dynamic> value) {
  return value.map((key, item) => MapEntry(key.toString(), item));
}

String previewFromDocumentJson(String bodyJson, {String fallback = ''}) {
  return previewText(documentJsonToPlainText(bodyJson, fallback: fallback));
}
