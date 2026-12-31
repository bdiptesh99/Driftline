/// Default local-time Daily Unpack Window: 18:30.
const int defaultUnpackHour = 18;
const int defaultUnpackMinute = 30;

String formatUnpackWindow(int hour, int minute) {
  final hh = hour.toString().padLeft(2, '0');
  final mm = minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Parses a 24-hour `HH:MM` local-time string, returning null when invalid.
({int hour, int minute})? tryParseUnpackWindow(String? raw) {
  if (raw == null) return null;
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw.trim());
  if (match == null) return null;
  final hour = int.tryParse(match.group(1)!);
  final minute = int.tryParse(match.group(2)!);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return (hour: hour, minute: minute);
}

/// Parses [raw] or falls back to the default 18:30.
({int hour, int minute}) parseUnpackWindow(String? raw) {
  return tryParseUnpackWindow(raw) ??
      (hour: defaultUnpackHour, minute: defaultUnpackMinute);
}

/// Next upcoming occurrence of the local-time unpack window strictly after
/// [now], returned as UTC for storage alongside the rest of the vault.
DateTime nextUnpackOccurrence(
  DateTime now, {
  required int hour,
  required int minute,
}) {
  if (hour < 0 || hour > 23) {
    throw ArgumentError.value(hour, 'hour', 'must be 0..23');
  }
  if (minute < 0 || minute > 59) {
    throw ArgumentError.value(minute, 'minute', 'must be 0..59');
  }
  final localNow = now.toLocal();
  var candidate = DateTime(
    localNow.year,
    localNow.month,
    localNow.day,
    hour,
    minute,
  );
  if (!candidate.isAfter(localNow)) {
    candidate = DateTime(
      localNow.year,
      localNow.month,
      localNow.day + 1,
      hour,
      minute,
    );
  }
  return candidate.toUtc();
}
