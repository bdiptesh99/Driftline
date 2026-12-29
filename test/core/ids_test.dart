import 'package:driftline/core/ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('content hash normalizes whitespace and case', () {
    final first = contentHash('  A quiet morning\nthought  ');
    final second = contentHash('a quiet morning thought');
    expect(first, second);
    expect(first.length, 40);
    expect(first, isNot(contentHash('a different thought')));
    expect(RegExp(r'^[0-9a-f]{40}$').hasMatch(first), isTrue);
  });

  test('thought content validation trims and rejects blank or oversized', () {
    expect(validateThoughtContent('  hello  '), 'hello');
    expect(() => validateThoughtContent('   '), throwsArgumentError);
    expect(
      () => validateThoughtContent('x' * (maxThoughtLength + 1)),
      throwsArgumentError,
    );
    expect(
      validateThoughtContent('x' * maxThoughtLength).length,
      maxThoughtLength,
    );
  });

  test('temperature must be unset or 1..5', () {
    validateTemperature(null);
    for (var value = 1; value <= 5; value++) {
      validateTemperature(value);
    }
    expect(() => validateTemperature(0), throwsArgumentError);
    expect(() => validateTemperature(6), throwsArgumentError);
  });

  test('uuid generator produces v4 ids', () {
    final first = newUuid();
    final second = newUuid();
    expect(first, isNot(second));
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(first),
      isTrue,
    );
  });
}
