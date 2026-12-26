String formatMediaDuration(int? durationMs) {
  final totalSeconds = ((durationMs ?? 0) / 1000).round().clamp(0, 24 * 3600);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(hours > 0 ? 2 : 1, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$mm:$ss';
}

String audioPlainLabel(int? durationMs) =>
    'Audio · ${formatMediaDuration(durationMs)}';

String videoPlainLabel(int? durationMs) =>
    'Video · ${formatMediaDuration(durationMs)}';
