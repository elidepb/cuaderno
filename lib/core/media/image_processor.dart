import 'dart:typed_data';

import 'package:image/image.dart' as img;

const maxImageBytes = 15 * 1024 * 1024;
const maxImageLongSide = 2048;
const thumbnailLongSide = 480;

class ImageTooLargeException implements Exception {
  const ImageTooLargeException();
}

class ImageDecodeException implements Exception {
  const ImageDecodeException();
}

class ProcessedImage {
  const ProcessedImage({
    required this.jpegBytes,
    required this.thumbnailBytes,
    required this.width,
    required this.height,
  });

  final Uint8List jpegBytes;
  final Uint8List thumbnailBytes;
  final int width;
  final int height;
}

/// Reescala al lado largo 2048 y guarda JPEG. Rechaza archivos de más de 15 MB.
ProcessedImage processNoteImage(Uint8List bytes) {
  if (bytes.length > maxImageBytes) {
    throw const ImageTooLargeException();
  }

  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const ImageDecodeException();
  }

  final resized = _resizeLongSide(decoded, maxImageLongSide);
  final thumb = _resizeLongSide(resized, thumbnailLongSide);
  return ProcessedImage(
    jpegBytes: Uint8List.fromList(img.encodeJpg(resized, quality: 85)),
    thumbnailBytes: Uint8List.fromList(img.encodeJpg(thumb, quality: 75)),
    width: resized.width,
    height: resized.height,
  );
}

img.Image _resizeLongSide(img.Image source, int maxLongSide) {
  final longSide = source.width > source.height ? source.width : source.height;
  if (longSide <= maxLongSide) return source;
  if (source.width >= source.height) {
    return img.copyResize(source, width: maxLongSide);
  }
  return img.copyResize(source, height: maxLongSide);
}
