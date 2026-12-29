/// Injectable UTC clock so capture, inference and lens windows are testable.
abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}

class FixedClock implements Clock {
  FixedClock(DateTime fixedNow) : _now = ensureUtc(fixedNow);

  DateTime _now;

  @override
  DateTime now() => _now;

  void set(DateTime value) {
    _now = ensureUtc(value);
  }
}

DateTime ensureUtc(DateTime value) => value.isUtc ? value : value.toUtc();
