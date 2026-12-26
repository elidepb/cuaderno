import 'package:flutter/material.dart';

import '../../core/media/media_duration.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../l10n/es.dart';

class RecordingBanner extends StatelessWidget {
  const RecordingBanner({
    super.key,
    required this.elapsed,
    required this.onStop,
  });

  final Duration elapsed;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('recording-banner'),
      color: CuadernoColors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            const Icon(
              Icons.fiber_manual_record,
              color: Color(0xFFB3261E),
              size: 16,
            ),
            const SizedBox(width: 8),
            const Text(
              Es.recordingLabel,
              style: TextStyle(
                color: CuadernoColors.title,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatMediaDuration(elapsed.inMilliseconds),
              style: const TextStyle(color: CuadernoColors.secondary),
            ),
            const Spacer(),
            TextButton(
              key: const Key('stop-recording'),
              onPressed: onStop,
              child: const Text(Es.stopRecording),
            ),
          ],
        ),
      ),
    );
  }
}
