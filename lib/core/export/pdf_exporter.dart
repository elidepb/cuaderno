import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../l10n/es.dart';
import '../media/file_store.dart';
import '../media/media_duration.dart';
import '../notes/block_codec.dart';
import '../theme/paper_palette.dart';
import 'export_filename.dart';
import 'export_media.dart';
import 'note_export_data.dart';
import 'pdf_fonts.dart';

class PdfExporter {
  PdfExporter({this._bundle});

  final AssetBundle? _bundle;

  Future<Uint8List> build({
    required NoteExportData data,
    required FileStore fileStore,
    ExportMediaCache? media,
  }) async {
    final cache =
        media ??
        await loadExportMedia(
          document: data.document,
          fileStore: fileStore,
          noteId: data.noteId,
        );
    final fonts = await loadPdfNoteFonts(data.fontFamily, bundle: _bundle);
    final paper = PdfColor.fromHex(normalizePaperHex(data.paperColor));
    const textColor = PdfColor.fromInt(0xFF2B2B2B);
    const secondary = PdfColor.fromInt(0xFF5C5C5C);
    final theme = pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold);
    final title = data.title.trim().isEmpty ? Es.untitledNote : data.title;
    final blocks = _PdfBlocks(
      fonts: fonts,
      media: cache,
      textColor: textColor,
      secondary: secondary,
    );

    final doc = pw.Document(title: title, creator: Es.appName);
    doc.addPage(
      pw.MultiPage(
        maxPages: 200,
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16 * PdfPageFormat.mm),
          theme: theme,
          buildBackground: (context) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Container(color: paper),
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${Es.appName}  ${context.pageNumber}',
            style: pw.TextStyle(
              font: fonts.regular,
              fontSize: 9,
              color: secondary,
            ),
          ),
        ),
        build: (context) => [
          pw.Text(
            title,
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: textColor,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            formatExportDate(data.updatedAt),
            style: pw.TextStyle(
              font: fonts.regular,
              fontSize: 11,
              color: secondary,
            ),
          ),
          pw.SizedBox(height: 16),
          ...blocks.buildNodes(data.document.root.children),
        ],
      ),
    );
    return doc.save();
  }
}

class _PdfBlocks {
  _PdfBlocks({
    required this.fonts,
    required this.media,
    required this.textColor,
    required this.secondary,
  });

  final PdfNoteFonts fonts;
  final ExportMediaCache media;
  final PdfColor textColor;
  final PdfColor secondary;

  List<pw.Widget> buildNodes(List<Node> nodes, {int indent = 0}) {
    final widgets = <pw.Widget>[];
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

  List<pw.Widget> _buildNode(
    Node node, {
    required int indent,
    required int numbered,
  }) {
    switch (node.type) {
      case ParagraphBlockKeys.type:
        return [_padded(indent, _rich(node, fontSize: 12))];
      case HeadingBlockKeys.type:
        final level = node.attributes[HeadingBlockKeys.level] as int? ?? 1;
        final size = switch (level) {
          1 => 20.0,
          2 => 16.0,
          _ => 14.0,
        };
        return [
          _padded(
            indent,
            _rich(node, fontSize: size, bold: true),
            top: 8,
            bottom: 4,
          ),
        ];
      case BulletedListBlockKeys.type:
        return [
          _padded(
            indent,
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 14,
                  child: pw.Text('•', style: _style(fontSize: 12)),
                ),
                pw.Expanded(child: _rich(node, fontSize: 12)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case NumberedListBlockKeys.type:
        final number =
            node.attributes[NumberedListBlockKeys.number] as int? ?? numbered;
        return [
          _padded(
            indent,
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 18,
                  child: pw.Text('$number.', style: _style(fontSize: 12)),
                ),
                pw.Expanded(child: _rich(node, fontSize: 12)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case TodoListBlockKeys.type:
        final checked = node.attributes[TodoListBlockKeys.checked] == true;
        return [
          _padded(
            indent,
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 22,
                  child: pw.Text(
                    checked ? '[x]' : '[ ]',
                    style: _style(fontSize: 11),
                  ),
                ),
                pw.Expanded(child: _rich(node, fontSize: 12)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case toggleListType:
        return [
          _padded(
            indent,
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 14,
                  child: pw.Text('v', style: _style(fontSize: 12)),
                ),
                pw.Expanded(child: _rich(node, fontSize: 12, bold: true)),
              ],
            ),
          ),
          ...buildNodes(node.children, indent: indent + 1),
        ];
      case TableBlockKeys.type:
        return [_padded(indent, _table(node), top: 6, bottom: 6)];
      case ImageBlockKeys.type:
        return [_padded(indent, _image(node), top: 6, bottom: 6)];
      case audioBlockType:
        return [_padded(indent, _audio(node), top: 6, bottom: 6)];
      case videoBlockType:
        return [_padded(indent, _video(node), top: 6, bottom: 6)];
      default:
        if (node.delta != null) {
          return [_padded(indent, _rich(node, fontSize: 12))];
        }
        return buildNodes(node.children, indent: indent);
    }
  }

  pw.Widget _table(Node node) {
    final table = TableNode(node: node);
    if (table.colsLen == 0 || table.rowsLen == 0) {
      return pw.SizedBox();
    }
    return pw.Table(
      border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFBDBDBD)),
      children: [
        for (var row = 0; row < table.rowsLen; row++)
          pw.TableRow(
            children: [
              for (var col = 0; col < table.colsLen; col++)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: buildNodes(table.getCell(col, row).children),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  pw.Widget _image(Node node) {
    final bytes = media.of(node).bytes;
    if (bytes == null || bytes.isEmpty) return _missingBox();
    return pw.Center(
      child: pw.Image(
        pw.MemoryImage(bytes),
        fit: pw.BoxFit.contain,
        height: 240,
      ),
    );
  }

  pw.Widget _audio(Node node) {
    if (!media.of(node).exists) return _missingBox();
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFE6E6E6)),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        children: [
          pw.Text('Audio', style: _style(fontSize: 12)),
          pw.Spacer(),
          pw.Text(
            formatMediaDuration(mediaDurationMsOf(node)),
            style: _style(fontSize: 12, color: secondary),
          ),
        ],
      ),
    );
  }

  pw.Widget _video(Node node) {
    final cached = media.of(node);
    if (!cached.exists && cached.thumbnailBytes == null) {
      return _missingBox();
    }
    final thumb = cached.thumbnailBytes;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (thumb != null && thumb.isNotEmpty)
          pw.Image(pw.MemoryImage(thumb), fit: pw.BoxFit.contain, height: 180)
        else
          pw.Container(
            height: 80,
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFF2B2B2B),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              Es.typeVideo,
              style: _style(fontSize: 12, color: PdfColors.white),
            ),
          ),
        pw.SizedBox(height: 4),
        pw.Text(
          videoPlainLabel(mediaDurationMsOf(node)),
          style: _style(fontSize: 11, color: secondary),
        ),
      ],
    );
  }

  pw.Widget _missingBox() {
    return pw.Container(
      height: 64,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFE6E6E6)),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Text(
        Es.imageMissing,
        style: _style(fontSize: 11, color: secondary),
      ),
    );
  }

  pw.Widget _rich(Node node, {required double fontSize, bool bold = false}) {
    final delta = node.delta;
    if (delta == null || delta.isEmpty) {
      return pw.SizedBox(height: fontSize);
    }
    return pw.RichText(
      text: pw.TextSpan(
        children: [
          for (final op in delta)
            if (op is TextInsert)
              pw.TextSpan(text: op.text, style: _spanStyle(op, fontSize, bold)),
        ],
      ),
    );
  }

  pw.TextStyle _spanStyle(TextInsert op, double fontSize, bool forceBold) {
    final attributes = op.attributes ?? const <String, dynamic>{};
    final bold = forceBold || attributes[AppFlowyRichTextKeys.bold] == true;
    final italic = attributes[AppFlowyRichTextKeys.italic] == true;
    final underline = attributes[AppFlowyRichTextKeys.underline] == true;
    final strike = attributes[AppFlowyRichTextKeys.strikethrough] == true;
    final href = attributes[AppFlowyRichTextKeys.href] as String?;
    final decorations = <pw.TextDecoration>[
      if (underline || href != null) pw.TextDecoration.underline,
      if (strike) pw.TextDecoration.lineThrough,
    ];
    return pw.TextStyle(
      font: bold ? fonts.bold : fonts.regular,
      fontBold: fonts.bold,
      fontSize: fontSize,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
      decoration: decorations.isEmpty
          ? pw.TextDecoration.none
          : pw.TextDecoration.combine(decorations),
      color: href != null ? const PdfColor.fromInt(0xFF1A4F8B) : textColor,
      lineSpacing: 2,
    );
  }

  pw.TextStyle _style({required double fontSize, PdfColor? color}) {
    return pw.TextStyle(
      font: fonts.regular,
      fontSize: fontSize,
      color: color ?? textColor,
    );
  }

  pw.Widget _padded(
    int indent,
    pw.Widget child, {
    double top = 2,
    double bottom = 2,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(
        left: indent * 14.0,
        top: top,
        bottom: bottom,
      ),
      child: child,
    );
  }
}
