import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/core/export/export_filename.dart';
import 'package:cuaderno/core/export/note_export_data.dart';
import 'package:cuaderno/core/export/pdf_exporter.dart';
import 'package:cuaderno/core/export/png_exporter.dart';
import 'package:cuaderno/core/media/file_store.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:cuaderno/core/theme/paper_palette.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el nombre de archivo se sanea y usa la fecha', () {
    final updatedAt = DateTime.utc(2026, 12, 23, 15).millisecondsSinceEpoch;
    expect(
      exportFileName(
        title: 'Lista / compras',
        updatedAt: updatedAt,
        extension: 'pdf',
      ),
      'lista-compras-${exportDateStamp(updatedAt)}.pdf',
    );
    expect(sanitizeExportTitle(''), 'nota');
    expect(sanitizeExportTitle('   '), 'nota');
    expect(sanitizeExportTitle(r'a\b:c*d?e"f<g>h|i'), 'a-b-c-d-e-f-g-h-i');
    expect(
      exportFileName(
        title: 'Nota larga',
        updatedAt: updatedAt,
        extension: 'png',
        part: 2,
        partCount: 3,
      ),
      'nota-larga-${exportDateStamp(updatedAt)}-02.png',
    );
    expect(
      exportFileName(title: '', updatedAt: updatedAt, extension: 'png'),
      'nota-${exportDateStamp(updatedAt)}.png',
    );
  });

  test('una nota con tabla genera un PDF no vacío', () async {
    final mediaDir = await Directory.systemTemp.createTemp('cuaderno-export-');
    addTearDown(() async {
      if (mediaDir.existsSync()) await mediaDir.delete(recursive: true);
    });
    final fileStore = FileStore(documentsDirectory: () async => mediaDir);
    final table = TableNode.fromList([
      ['Pan', '2'],
      ['Leche', '1'],
    ]);
    final document = Document(
      root: Node(type: 'page', children: [table.node]),
    );
    final data = NoteExportData(
      title: 'Mercado',
      bodyJson: encodeNoteDocument(document),
      plainText: documentToPlainText(document),
      fontFamily: 'sans',
      paperColor: PaperPalette.swatches[1].hex,
      updatedAt: DateTime.utc(2026, 12, 23).millisecondsSinceEpoch,
    );

    final bytes = await PdfExporter().build(data: data, fileStore: fileStore);
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('una nota corta genera un solo PNG', () async {
    final mediaDir = await Directory.systemTemp.createTemp('cuaderno-png-');
    addTearDown(() async {
      if (mediaDir.existsSync()) await mediaDir.delete(recursive: true);
    });
    final fileStore = FileStore(documentsDirectory: () async => mediaDir);
    final document = Document(
      root: Node(
        type: 'page',
        children: [paragraphNode(text: 'Hola cuaderno')],
      ),
    );
    final data = NoteExportData(
      title: 'Corta',
      bodyJson: encodeNoteDocument(document),
      plainText: 'Hola cuaderno',
      fontFamily: 'sans',
      paperColor: PaperPalette.whiteHex,
      updatedAt: DateTime.utc(2026, 12, 23).millisecondsSinceEpoch,
    );

    final pngs = await PngExporter().build(data: data, fileStore: fileStore);

    expect(pngs, hasLength(1));
    expect(pngs.first.bytes, isNotEmpty);
    expect(pngs.first.width, 1080);
    expect(pngs.first.height, lessThanOrEqualTo(pngExportMaxHeight));
    expect(pngs.first.bytes.take(8).toList(), [
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ]);
  });
}
