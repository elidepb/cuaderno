import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/es.dart';
import 'insert_media_node.dart';
import 'local_image_block.dart';

Future<ImageSource?> showInsertImageSheet(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text(Es.insertImageTitle)),
            ListTile(
              key: const Key('insert-from-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(Es.insertFromCamera),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              key: const Key('insert-from-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(Es.insertFromGallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> insertLocalImageNode(
  EditorState editorState, {
  required String noteId,
  required String attachmentId,
}) {
  return insertMediaNode(
    editorState,
    localImageNodeForNote(noteId: noteId, attachmentId: attachmentId),
  );
}
