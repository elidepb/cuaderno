import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

enum MediaPermissionResult { granted, denied }

Future<MediaPermissionResult> ensureCameraPermission() async {
  final status = await Permission.camera.request();
  if (status.isGranted || status.isLimited) {
    return MediaPermissionResult.granted;
  }
  return MediaPermissionResult.denied;
}

Future<MediaPermissionResult> ensureMicrophonePermission() async {
  final status = await Permission.microphone.request();
  if (status.isGranted || status.isLimited) {
    return MediaPermissionResult.granted;
  }
  return MediaPermissionResult.denied;
}

Future<MediaPermissionResult> ensureGalleryVideoPermission() async {
  if (Platform.isAndroid) {
    final videos = await Permission.videos.request();
    if (videos.isGranted || videos.isLimited) {
      return MediaPermissionResult.granted;
    }
    final storage = await Permission.storage.request();
    if (storage.isGranted || storage.isLimited) {
      return MediaPermissionResult.granted;
    }
    // En Android 13+ el Photo Picker puede abrir aunque videos quede denegado.
    return MediaPermissionResult.granted;
  }

  final photos = await Permission.photos.request();
  if (photos.isGranted || photos.isLimited) {
    return MediaPermissionResult.granted;
  }
  return MediaPermissionResult.denied;
}

Future<MediaPermissionResult> ensureGalleryPermission() async {
  final photos = await Permission.photos.request();
  if (photos.isGranted || photos.isLimited) {
    return MediaPermissionResult.granted;
  }

  if (Platform.isAndroid) {
    final storage = await Permission.storage.request();
    if (storage.isGranted || storage.isLimited) {
      return MediaPermissionResult.granted;
    }
    // En Android 13+ el Photo Picker puede abrir aunque photos quede denegado.
    return MediaPermissionResult.granted;
  }

  return MediaPermissionResult.denied;
}
