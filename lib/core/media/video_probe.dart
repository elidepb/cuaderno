import 'dart:io';
import 'dart:typed_data';

import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:video_player/video_player.dart';

class VideoProbe {
  const VideoProbe({
    required this.durationMs,
    required this.width,
    required this.height,
  });

  final int durationMs;
  final int width;
  final int height;
}

Future<VideoProbe> probeVideoFile(File file) async {
  final controller = VideoPlayerController.file(file);
  try {
    await controller.initialize();
    final size = controller.value.size;
    return VideoProbe(
      durationMs: controller.value.duration.inMilliseconds,
      width: size.width.round(),
      height: size.height.round(),
    );
  } finally {
    await controller.dispose();
  }
}

Future<Uint8List?> buildVideoThumbnail(String videoPath) async {
  try {
    return await FcNativeVideoThumbnail().saveThumbnailToBytes(
      srcFile: videoPath,
      width: 720,
      height: 720,
      quality: 70,
    );
  } catch (_) {
    return null;
  }
}
