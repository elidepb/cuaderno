import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:screenshot_kit/screenshot_kit.dart';

import '../../features/export/note_export_view.dart';
import '../media/file_store.dart';
import '../theme/paper_palette.dart';
import 'export_media.dart';
import 'note_export_data.dart';

const pngExportMaxHeight = 8000;
const pngExportPixelRatio = 2.0;

class PngSlice {
  const PngSlice({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

class PngExporter {
  Future<List<PngSlice>> build({
    BuildContext? context,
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
    if (context != null && !context.mounted) {
      throw StateError('La exportación se canceló.');
    }

    final paper = parsePaperColor(data.paperColor);
    final result = await ScreenshotController().captureWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Material(
            color: paper,
            child: NoteExportView(data: data, media: cache),
          ),
        ),
      ),
      context: context,
      constraints: const BoxConstraints(
        minWidth: noteExportLogicalWidth,
        maxWidth: noteExportLogicalWidth,
      ),
      pixelRatio: pngExportPixelRatio,
      background: paper,
    );

    return splitPngIfNeeded(result.bytes, maxHeight: pngExportMaxHeight);
  }
}

List<PngSlice> splitPngIfNeeded(
  Uint8List bytes, {
  int maxHeight = pngExportMaxHeight,
}) {
  final decoded = img.decodePng(bytes);
  if (decoded == null) {
    throw StateError('No se pudo leer el PNG exportado.');
  }
  if (decoded.height <= maxHeight) {
    return [
      PngSlice(bytes: bytes, width: decoded.width, height: decoded.height),
    ];
  }

  final slices = <PngSlice>[];
  for (var top = 0; top < decoded.height; top += maxHeight) {
    final height = (top + maxHeight > decoded.height)
        ? decoded.height - top
        : maxHeight;
    final crop = img.copyCrop(
      decoded,
      x: 0,
      y: top,
      width: decoded.width,
      height: height,
    );
    slices.add(
      PngSlice(
        bytes: Uint8List.fromList(img.encodePng(crop)),
        width: crop.width,
        height: crop.height,
      ),
    );
  }
  return slices;
}
