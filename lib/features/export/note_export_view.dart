import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../core/export/export_filename.dart';
import '../../core/export/export_media.dart';
import '../../core/export/note_export_data.dart';
import '../../core/media/media_duration.dart';
import '../../core/notes/block_codec.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../core/theme/paper_palette.dart';
import '../../l10n/es.dart';

/// Ancho lógico de la hoja exportada. Con `pixelRatio` 2 sale a 1080 px.
const noteExportLogicalWidth = 540.0;

class NoteExportView extends StatelessWidget {
  const NoteExportView({super.key, required this.data, required this.media});

  final NoteExportData data;
  final ExportMediaCache media;

  @override
  Widget build(BuildContext context) {
    final paper = parsePaperColor(data.paperColor);
    final family = NoteFonts.familyOf(data.fontFamily);
    final title = data.title.trim().isEmpty ? Es.untitledNote : data.title;

    return ColoredBox(
      key: const Key('note-export-view'),
      color: paper,
      child: SizedBox(
        width: noteExportLogicalWidth,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 36),
          child: DefaultTextStyle(
            style: TextStyle(
              fontFamily: family,
              fontSize: 16,
              height: 1.4,
              color: CuadernoColors.title,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: family,
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: CuadernoColors.title,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatExportDate(data.updatedAt),
                  style: TextStyle(
                    fontFamily: family,
                    fontSize: 13,
                    color: CuadernoColors.secondary,
                  ),
                ),
                const SizedBox(height: 18),
                ..._ExportBlocks(
                  media: media,
                  fontFamily: family,
                ).buildNodes(data.document.root.children),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExportBlocks {
  const _ExportBlocks({required this.media, required this.fontFamily});

  final ExportMediaCache media;
  final String fontFamily;

  List<Widget> buildNodes(List<Node> nodes, {int indent = 0}) {
    final widgets = <Widget>[];
    var numbered = 0;
    for (final node in nodes) {
      if (node.type == NumberedListBlockKeys.type) {
        numbered += 1;
      } else {
        numbered = 0;
      }
      widgets.addAll(_buildNode(node, indent: indent, numbered: numbered));
    }
    return widgets;
  }

  List<Widget> _buildNode(
    Node node, {
    required int indent,
    required int numbered,
  }) {
    switch (node.type) {
      case ParagraphBlockKeys.type:
        return [_pad(indent, _rich(node))];
      case HeadingBlockKeys.type:
        final level = node.attributes[HeadingBlockKeys.level] as int? ?? 1;
        final size = switch (level) {
          1 => 26.0,
          2 => 22.0,
          _ => 18.0,
        };
        return [
          _pad(
            indent,
            _rich(node, fontSize: size, weight: FontWeight.w600),
            top: 10,
            bottom: 4,
          ),
        ];
      case BulletedListBlockKeys.type:
        return [
          _pad(
            indent,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: 18, child: Text('•')),
                Expanded(child: _rich(node)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case NumberedListBlockKeys.type:
        final number =
            node.attributes[NumberedListBlockKeys.number] as int? ?? numbered;
        return [
          _pad(
            indent,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 24, child: Text('$number.')),
                Expanded(child: _rich(node)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case TodoListBlockKeys.type:
        final checked = node.attributes[TodoListBlockKeys.checked] == true;
        return [
          _pad(
            indent,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  checked ? Icons.check_box : Icons.check_box_outline_blank,
                  size: 22,
                  color: CuadernoColors.title,
                ),
                const SizedBox(width: 8),
                Expanded(child: _rich(node)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case toggleListType:
        return [
          _pad(
            indent,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.expand_more,
                  size: 22,
                  color: CuadernoColors.title,
                ),
                const SizedBox(width: 4),
                Expanded(child: _rich(node, weight: FontWeight.w600)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case TableBlockKeys.type:
        return [_pad(indent, _table(node), top: 8, bottom: 8)];
      case ImageBlockKeys.type:
        return [_pad(indent, _image(node), top: 8, bottom: 8)];
      case audioBlockType:
        return [_pad(indent, _audio(node), top: 8, bottom: 8)];
      case videoBlockType:
        return [_pad(indent, _video(node), top: 8, bottom: 8)];
      default:
        if (node.delta != null) return [_pad(indent, _rich(node))];
        return buildNodes(node.children, indent: indent);
    }
  }

  Widget _table(Node node) {
    final table = TableNode(node: node);
    if (table.colsLen == 0 || table.rowsLen == 0) {
      return const SizedBox.shrink();
    }
    return Table(
      border: TableBorder.all(color: CuadernoColors.divider),
      children: [
        for (var row = 0; row < table.rowsLen; row++)
          TableRow(
            children: [
              for (var col = 0; col < table.colsLen; col++)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: buildNodes(table.getCell(col, row).children),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _image(Node node) {
    final bytes = media.of(node).bytes;
    if (bytes == null || bytes.isEmpty) return const _MissingExportMedia();
    return Image.memory(bytes, fit: BoxFit.contain, width: double.infinity);
  }

  Widget _audio(Node node) {
    if (!media.of(node).exists) return const _MissingExportMedia();
    return Container(
      key: const Key('export-audio-block'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: CuadernoColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CuadernoColors.divider),
      ),
      child: Row(
        children: [
          const Icon(Icons.mic_none, color: CuadernoColors.secondary),
          const SizedBox(width: 8),
          const Expanded(child: Text(Es.audioLabel)),
          Text(
            formatMediaDuration(mediaDurationMsOf(node)),
            style: const TextStyle(color: CuadernoColors.secondary),
          ),
        ],
      ),
    );
  }

  Widget _video(Node node) {
    final cached = media.of(node);
    if (!cached.exists && cached.thumbnailBytes == null) {
      return const _MissingExportMedia();
    }
    final thumb = cached.thumbnailBytes;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: Colors.black,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumb != null && thumb.isNotEmpty)
                Image.memory(thumb, fit: BoxFit.cover)
              else
                const Center(
                  child: Icon(Icons.videocam, color: Colors.white70, size: 48),
                ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  width: double.infinity,
                  color: const Color.fromARGB(140, 0, 0, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    formatMediaDuration(mediaDurationMsOf(node)),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rich(
    Node node, {
    double fontSize = 16,
    FontWeight weight = FontWeight.w400,
  }) {
    final delta = node.delta;
    if (delta == null || delta.isEmpty) {
      return SizedBox(height: fontSize);
    }
    return Text.rich(
      TextSpan(
        children: [
          for (final op in delta)
            if (op is TextInsert) _span(op, fontSize: fontSize, weight: weight),
        ],
      ),
    );
  }

  TextSpan _span(
    TextInsert op, {
    required double fontSize,
    required FontWeight weight,
  }) {
    final attributes = op.attributes ?? const <String, dynamic>{};
    final bold = attributes[AppFlowyRichTextKeys.bold] == true;
    final italic = attributes[AppFlowyRichTextKeys.italic] == true;
    final underline = attributes[AppFlowyRichTextKeys.underline] == true;
    final strike = attributes[AppFlowyRichTextKeys.strikethrough] == true;
    final href = attributes[AppFlowyRichTextKeys.href] as String?;
    final decorations = <TextDecoration>[
      if (underline || href != null) TextDecoration.underline,
      if (strike) TextDecoration.lineThrough,
    ];
    return TextSpan(
      text: op.text,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: 1.4,
        fontWeight: bold ? FontWeight.w600 : weight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        decoration: decorations.isEmpty
            ? TextDecoration.none
            : TextDecoration.combine(decorations),
        color: href != null ? const Color(0xFF1A4F8B) : CuadernoColors.title,
      ),
    );
  }

  Widget _pad(int indent, Widget child, {double top = 3, double bottom = 3}) {
    return Padding(
      padding: EdgeInsets.only(left: indent * 16.0, top: top, bottom: bottom),
      child: child,
    );
  }
}

class _MissingExportMedia extends StatelessWidget {
  const _MissingExportMedia();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CuadernoColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CuadernoColors.divider),
      ),
      child: const Text(
        Es.imageMissing,
        style: TextStyle(color: CuadernoColors.secondary),
      ),
    );
  }
}
