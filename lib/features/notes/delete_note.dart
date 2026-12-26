import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/notes_providers.dart';
import '../../core/db/notes_repository.dart';
import '../../l10n/es.dart';

final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<bool> confirmDeleteNote(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(Es.deleteNoteTitle),
      content: const Text(Es.deleteNoteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(Es.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(Es.delete),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Borra la nota y ofrece deshacer mientras el aviso sigue en pantalla.
Future<void> deleteNoteWithUndo({
  required WidgetRef ref,
  required String noteId,
}) async {
  final repo = ref.read(notesRepositoryProvider);
  final snapshot = await repo.deleteNoteForUndo(noteId);
  if (snapshot == null) return;
  _showDeletedSnackBar(repo: repo, snapshot: snapshot);
}

void _showDeletedSnackBar({
  required NotesRepository repo,
  required DeletedNoteSnapshot snapshot,
}) {
  final messenger = rootScaffoldMessengerKey.currentState;
  if (messenger == null) {
    unawaited(repo.purgeDeletedNoteMedia(snapshot.note.id));
    return;
  }

  messenger.hideCurrentSnackBar();
  final controller = messenger.showSnackBar(
    SnackBar(
      content: const Text(Es.noteDeleted),
      duration: const Duration(seconds: 5),
      persist: false,
      action: SnackBarAction(
        label: Es.undo,
        onPressed: () {
          unawaited(repo.restoreDeletedNote(snapshot));
        },
      ),
    ),
  );
  unawaited(
    controller.closed.then((reason) async {
      if (reason == SnackBarClosedReason.action) return;
      await repo.purgeDeletedNoteMedia(snapshot.note.id);
    }),
  );
}
