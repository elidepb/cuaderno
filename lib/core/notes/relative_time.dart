String formatRelativeTime(int epochMs, {DateTime? now}) {
  final local = DateTime.fromMillisecondsSinceEpoch(
    epochMs,
    isUtc: true,
  ).toLocal();
  final current = now ?? DateTime.now();
  final diff = current.difference(local);

  if (diff.inSeconds < 45) return 'Ahora';
  if (diff.inMinutes < 60) {
    final minutes = diff.inMinutes.clamp(1, 59);
    return 'Hace $minutes min';
  }
  if (diff.inHours < 24 && current.day == local.day) {
    final hours = diff.inHours.clamp(1, 23);
    return 'Hace $hours h';
  }

  final yesterday = DateTime(current.year, current.month, current.day - 1);
  if (local.year == yesterday.year &&
      local.month == yesterday.month &&
      local.day == yesterday.day) {
    return 'Ayer';
  }

  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}
