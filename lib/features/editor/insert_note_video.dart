import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../l10n/es.dart';

Future<ImageSource?> showInsertVideoSheet(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text(Es.insertVideoTitle)),
            ListTile(
              key: const Key('insert-video-from-gallery'),
              leading: const Icon(Icons.video_library_outlined),
              title: const Text(Es.insertFromGallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              key: const Key('insert-video-from-camera'),
              leading: const Icon(Icons.videocam_outlined),
              title: const Text(Es.insertFromCamera),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
          ],
        ),
      );
    },
  );
}

String videoExtensionOf(String path) {
  final ext = p.extension(path).toLowerCase();
  if (ext.isEmpty) return '.mp4';
  return ext;
}

String videoMimeOf(String path) {
  return switch (videoExtensionOf(path)) {
    '.mov' => 'video/quicktime',
    '.webm' => 'video/webm',
    '.3gp' => 'video/3gpp',
    '.mkv' => 'video/x-matroska',
    _ => 'video/mp4',
  };
}
