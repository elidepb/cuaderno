const maxAudioDuration = Duration(minutes: 10);
const maxVideoBytes = 80 * 1024 * 1024;
const maxVideoDuration = Duration(minutes: 3);

enum VideoRejectReason { tooLarge, tooLong, unreadable }

VideoRejectReason? videoRejectReason({required int byteSize, int? durationMs}) {
  if (byteSize > maxVideoBytes) return VideoRejectReason.tooLarge;
  if (durationMs != null && durationMs > maxVideoDuration.inMilliseconds) {
    return VideoRejectReason.tooLong;
  }
  return null;
}
