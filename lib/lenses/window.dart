import '../domain/thought.dart';
import '../inference/similarity.dart';

const int defaultWindowDays = 30;

class WindowBounds {
  const WindowBounds({required this.start, required this.end});
  final DateTime start;
  final DateTime end;
}

WindowBounds windowBounds(DateTime now, int days) {
  final utcNow = now.toUtc();
  return WindowBounds(
    start: utcNow.subtract(Duration(days: days)),
    end: utcNow,
  );
}

List<Thought> thoughtsInWindow(
  List<Thought> thoughts,
  DateTime start,
  DateTime end,
) {
  return thoughts
      .where(
        (thought) =>
            !thought.isDeleted &&
            !thought.createdAt.isBefore(start) &&
            !thought.createdAt.isAfter(end),
      )
      .toList()
    ..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
}

double dayFraction(DateTime createdAt, DateTime start, DateTime end) {
  final total = end.difference(start).inMicroseconds;
  if (total <= 0) return 0.0;
  final value = createdAt.difference(start).inMicroseconds / total;
  return roundTo(value.clamp(0.0, 1.0).toDouble(), 4);
}

double dayNumber(Thought thought, DateTime start, DateTime end, int days) {
  return roundTo(dayFraction(thought.createdAt, start, end) * days, 2);
}

String isoDate(DateTime value) {
  final utc = value.toUtc();
  final year = utc.year.toString().padLeft(4, '0');
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
