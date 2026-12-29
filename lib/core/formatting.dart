const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// UTC ISO-8601 without unnecessary fractional seconds.
String formatUtcIso(DateTime value) {
  final utc = value.toUtc();
  final year = utc.year.toString().padLeft(4, '0');
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  final hour = utc.hour.toString().padLeft(2, '0');
  final minute = utc.minute.toString().padLeft(2, '0');
  final second = utc.second.toString().padLeft(2, '0');
  final base = '$year-$month-${day}T$hour:$minute:$second';
  if (utc.millisecond == 0 && utc.microsecond == 0) {
    return '${base}Z';
  }
  final fraction = (utc.millisecond * 1000 + utc.microsecond)
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '$base.$fraction'
      'Z';
}

DateTime? tryParseUtc(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(value.trim());
  if (parsed == null) return null;
  return parsed.isUtc ? parsed : parsed.toUtc();
}

String formatShortDate(DateTime value) {
  final local = value.toLocal();
  return '${_months[local.month - 1]} ${local.day}';
}

String formatDateTime(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${formatShortDate(local)} · $hour:$minute';
}

String formatAge(DateTime now, DateTime then) {
  final delta = now.toUtc().difference(then.toUtc());
  if (delta.inMinutes < 1) return 'just now';
  if (delta.inHours < 1) return '${delta.inMinutes}m ago';
  if (delta.inDays < 1) return '${delta.inHours}h ago';
  if (delta.inDays == 1) return 'yesterday';
  return '${delta.inDays}d ago';
}

String temperatureLabel(double value) {
  final rounded = value.round();
  final clamped = rounded < 1 ? 1 : (rounded > 5 ? 5 : rounded);
  switch (clamped) {
    case 1:
      return 'Tense';
    case 2:
      return 'Tender';
    case 3:
      return 'Neutral';
    case 4:
      return 'Calm';
    default:
      return 'Bright';
  }
}

String formatTemperatureValue(double value) {
  final fixed = value.toStringAsFixed(1);
  return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
}
