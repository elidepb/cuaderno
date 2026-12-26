import 'dart:io';
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';

import '../media/file_store.dart';
import '../notes/block_codec.dart';

class ExportMediaFile {
  const ExportMediaFile({this.file, this.bytes, this.thumbnailBytes});

  final File? file;
  final Uint8List? bytes;
  final Uint8List? thumbnailBytes;

  bool get exists => file != null;
}

/// Precarga fotos y miniaturas para el PNG y el PDF.
class ExportMediaCache {
  ExportMediaCache(this._files);

  final Map<String, ExportMediaFile> _files;

  ExportMediaFile of(Node node) {
    final key = mediaKeyOf(node);
    if (key == null) return const ExportMediaFile();
    return _files[key] ?? const ExportMediaFile();
  }
}

String? mediaKeyOf(Node node) {
  final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
  if (attachmentId != null && attachmentId.isNotEmpty) return attachmentId;
  final relative = node.attributes['relativePath'] as String?;
  if (relative != null && relative.isNotEmpty) return relative;
  return null;
}

int? mediaDurationMsOf(Node node) {
  final value = node.attributes[mediaDurationMsKey];
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

Future<ExportMediaCache> loadExportMedia({
  required Document document,
  required FileStore fileStore,
  String? noteId,
}) async {
  final files = <String, ExportMediaFile>{};
  await _collect(document.root, files, fileStore, noteId);
  return ExportMediaCache(files);
}

Future<void> _collect(
  Node node,
  Map<String, ExportMediaFile> files,
  FileStore fileStore,
  String? noteId,
) async {
  if (node.type == ImageBlockKeys.type ||
      node.type == audioBlockType ||
      node.type == videoBlockType) {
    final key = mediaKeyOf(node);
    if (key != null && !files.containsKey(key)) {
      files[key] = await _loadNodeMedia(node, fileStore, noteId);
    }
  }
  for (final child in node.children) {
    await _collect(child, files, fileStore, noteId);
  }
}

Future<ExportMediaFile> _loadNodeMedia(
  Node node,
  FileStore fileStore,
  String? fallbackNoteId,
) async {
  final file = await resolveExportMediaFile(node, fileStore, fallbackNoteId);
  Uint8List? bytes;
  Uint8List? thumbnailBytes;
  if (file != null && node.type == ImageBlockKeys.type) {
    bytes = await file.readAsBytes();
  }
  if (node.type == videoBlockType) {
    final thumb = await resolveExportThumbnail(node, fileStore, fallbackNoteId);
    if (thumb != null) {
      thumbnailBytes = await thumb.readAsBytes();
    }
  }
  return ExportMediaFile(
    file: file,
    bytes: bytes,
    thumbnailBytes: thumbnailBytes,
  );
}

Future<File?> resolveExportMediaFile(
  Node node,
  FileStore fileStore,
  String? fallbackNoteId,
) async {
  final relative = node.attributes['relativePath'] as String?;
  if (relative != null && relative.isNotEmpty) {
    final file = await fileStore.resolve(relative);
    if (file.existsSync()) return file;
  }

  final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
  final noteId = (node.attributes['noteId'] as String?) ?? fallbackNoteId;
  if (attachmentId == null ||
      attachmentId.isEmpty ||
      noteId == null ||
      noteId.isEmpty) {
    return null;
  }

  final guessed = switch (node.type) {
    audioBlockType => FileStore.audioRelativePath(noteId, attachmentId),
    videoBlockType => FileStore.videoRelativePath(noteId, attachmentId),
    _ => FileStore.imageRelativePath(noteId, attachmentId),
  };
  final file = await fileStore.resolve(guessed);
  if (file.existsSync()) return file;
  return null;
}

Future<File?> resolveExportThumbnail(
  Node node,
  FileStore fileStore,
  String? fallbackNoteId,
) async {
  final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
  final noteId = (node.attributes['noteId'] as String?) ?? fallbackNoteId;
  if (attachmentId == null ||
      attachmentId.isEmpty ||
      noteId == null ||
      noteId.isEmpty) {
    return null;
  }
  final file = await fileStore.resolve(
    FileStore.thumbnailRelativePath(noteId, attachmentId),
  );
  if (file.existsSync()) return file;
  return null;
}
