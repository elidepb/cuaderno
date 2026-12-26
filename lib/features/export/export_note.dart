import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/export/export_filename.dart';
import '../../core/export/export_media.dart';
import '../../core/export/export_share.dart';
import '../../core/export/note_export_data.dart';
import '../../core/export/pdf_exporter.dart';
import '../../core/export/png_exporter.dart';
import '../../core/media/file_store.dart';
import '../../l10n/es.dart';

enum NoteExportFormat { png, pdf }

Future<void> exportNote({
  required BuildContext context,
  required NoteExportData data,
  required FileStore fileStore,
  ExportSharer sharer = const SharePlusSharer(),
  Future<Directory> Function()? temporaryDirectory,
}) async {
  final format = await showNoteExportFormatSheet(context);
  if (format == null || !context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return const PopScope(
        canPop: false,
        child: Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, 24, 28, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(Es.exporting),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  var progressOpen = true;
  try {
    final files = await buildExportFiles(
      context: context,
      data: data,
      fileStore: fileStore,
      format: format,
      temporaryDirectory: temporaryDirectory,
    );
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      progressOpen = false;
    }
    await sharer.shareFiles(files);
  } catch (_) {
    if (context.mounted) {
      if (progressOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(Es.exportFailed)));
    }
  }
}

Future<List<File>> buildExportFiles({
  required BuildContext context,
  required NoteExportData data,
  required FileStore fileStore,
  required NoteExportFormat format,
  Future<Directory> Function()? temporaryDirectory,
}) async {
  final media = await loadExportMedia(
    document: data.document,
    fileStore: fileStore,
    noteId: data.noteId,
  );
  final dir = await (temporaryDirectory ?? getTemporaryDirectory)();
  final exportDir = Directory(p.join(dir.path, 'cuaderno-export'));
  await exportDir.create(recursive: true);

  if (format == NoteExportFormat.pdf) {
    final bytes = await PdfExporter().build(
      data: data,
      fileStore: fileStore,
      media: media,
    );
    final file = File(
      p.join(
        exportDir.path,
        exportFileName(
          title: data.title,
          updatedAt: data.updatedAt,
          extension: 'pdf',
        ),
      ),
    );
    await file.writeAsBytes(bytes, flush: true);
    return [file];
  }

  if (!context.mounted) {
    throw StateError('La exportación se canceló.');
  }
  final slices = await PngExporter().build(
    context: context,
    data: data,
    fileStore: fileStore,
    media: media,
  );
  final files = <File>[];
  for (var i = 0; i < slices.length; i++) {
    final file = File(
      p.join(
        exportDir.path,
        exportFileName(
          title: data.title,
          updatedAt: data.updatedAt,
          extension: 'png',
          part: i + 1,
          partCount: slices.length,
        ),
      ),
    );
    await file.writeAsBytes(slices[i].bytes, flush: true);
    files.add(file);
  }
  return files;
}

Future<NoteExportFormat?> showNoteExportFormatSheet(BuildContext context) {
  return showModalBottomSheet<NoteExportFormat>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text(Es.exportFormatTitle)),
            ListTile(
              key: const Key('export-png'),
              leading: const Icon(Icons.image_outlined),
              title: const Text(Es.exportAsPng),
              onTap: () => Navigator.pop(context, NoteExportFormat.png),
            ),
            ListTile(
              key: const Key('export-pdf'),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text(Es.exportAsPdf),
              onTap: () => Navigator.pop(context, NoteExportFormat.pdf),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
