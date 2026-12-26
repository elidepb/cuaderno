import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'image_processor.dart';

class StoredImage {
  const StoredImage({
    required this.relativePath,
    required this.thumbnailRelativePath,
    required this.byteSize,
    required this.width,
    required this.height,
  });

  final String relativePath;
  final String thumbnailRelativePath;
  final int byteSize;
  final int width;
  final int height;
}

/// Medios locales en `documents/media/{noteId}/`.
class FileStore {
  FileStore({Future<Directory> Function()? documentsDirectory})
    : _documentsDirectory =
          documentsDirectory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documentsDirectory;

  static String imageRelativePath(String noteId, String attachmentId) {
    return p.join('media', noteId, '$attachmentId.jpg');
  }

  static String thumbnailRelativePath(String noteId, String attachmentId) {
    return p.join('media', noteId, '${attachmentId}_thumb.jpg');
  }

  static String audioRelativePath(String noteId, String attachmentId) {
    return p.join('media', noteId, '$attachmentId.m4a');
  }

  static String videoRelativePath(
    String noteId,
    String attachmentId, {
    String extension = '.mp4',
  }) {
    final ext = extension.startsWith('.') ? extension : '.$extension';
    return p.join('media', noteId, '$attachmentId$ext');
  }

  Future<Directory> documentsDir() => _documentsDirectory();

  Future<File> resolve(String relativePath) async {
    final root = await documentsDir();
    return File(p.join(root.path, relativePath));
  }

  Future<StoredImage> saveNoteImage({
    required String noteId,
    required String attachmentId,
    required Uint8List bytes,
  }) async {
    final processed = processNoteImage(bytes);
    final relativePath = imageRelativePath(noteId, attachmentId);
    final thumbPath = thumbnailRelativePath(noteId, attachmentId);
    final file = await resolve(relativePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(processed.jpegBytes, flush: true);
    final thumb = await resolve(thumbPath);
    await thumb.writeAsBytes(processed.thumbnailBytes, flush: true);
    return StoredImage(
      relativePath: relativePath,
      thumbnailRelativePath: thumbPath,
      byteSize: processed.jpegBytes.length,
      width: processed.width,
      height: processed.height,
    );
  }

  Future<File> prepareRelativeFile(String relativePath) async {
    final file = await resolve(relativePath);
    await file.parent.create(recursive: true);
    return file;
  }

  Future<int> saveNoteAudio({
    required String sourcePath,
    required String relativePath,
  }) async {
    final source = File(sourcePath);
    final dest = await prepareRelativeFile(relativePath);
    if (source.path != dest.path) {
      await source.copy(dest.path);
    }
    return dest.length();
  }

  Future<int> saveNoteVideo({
    required String sourcePath,
    required String relativePath,
    Uint8List? thumbnailBytes,
    required String thumbnailRelativePath,
  }) async {
    final source = File(sourcePath);
    final dest = await prepareRelativeFile(relativePath);
    if (source.path != dest.path) {
      await source.copy(dest.path);
    }
    if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
      final thumb = await resolve(thumbnailRelativePath);
      await thumb.parent.create(recursive: true);
      await thumb.writeAsBytes(thumbnailBytes, flush: true);
    }
    return dest.length();
  }

  Future<void> deleteNoteMedia(String noteId) async {
    final root = await documentsDir();
    final dir = Directory(p.join(root.path, 'media', noteId));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  Future<void> deleteAttachmentFiles({
    required String noteId,
    required String attachmentId,
  }) async {
    final root = await documentsDir();
    final dir = Directory(p.join(root.path, 'media', noteId));
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (name == attachmentId ||
          name.startsWith('$attachmentId.') ||
          name.startsWith('${attachmentId}_')) {
        await entity.delete();
      }
    }
  }

  /// Borra carpetas de notas que ya no existen y archivos sin adjunto.
  Future<int> sweepOrphanMedia({
    required Set<String> livingNoteIds,
    required Set<String> keepRelativePaths,
  }) async {
    final root = await documentsDir();
    final media = Directory(p.join(root.path, 'media'));
    if (!await media.exists()) return 0;

    var removed = 0;
    await for (final entity in media.list()) {
      if (entity is File) {
        await entity.delete();
        removed++;
        continue;
      }
      if (entity is! Directory) continue;

      final noteId = p.basename(entity.path);
      if (!livingNoteIds.contains(noteId)) {
        await entity.delete(recursive: true);
        removed++;
        continue;
      }

      await for (final child in entity.list()) {
        if (child is Directory) {
          await child.delete(recursive: true);
          removed++;
          continue;
        }
        if (child is! File) continue;
        final relative = p.join('media', noteId, p.basename(child.path));
        if (!keepRelativePaths.contains(relative)) {
          await child.delete();
          removed++;
        }
      }
    }
    return removed;
  }
}
