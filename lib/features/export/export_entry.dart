import 'package:flutter/material.dart';

import '../../core/export/note_export_data.dart';
import '../../core/media/file_store.dart';
import '../../l10n/es.dart';
import 'export_note.dart' deferred as export_impl;

/// Carga el motor de PDF/PNG solo al exportar, para no congelar el arranque.
Future<void> exportNote({
  required BuildContext context,
  required NoteExportData data,
  required FileStore fileStore,
}) async {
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

  try {
    await export_impl.loadLibrary();
  } catch (_) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(Es.exportFailed)));
    }
    return;
  }

  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();
  await export_impl.exportNote(
    context: context,
    data: data,
    fileStore: fileStore,
  );
}
