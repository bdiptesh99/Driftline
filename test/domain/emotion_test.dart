import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/vent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('raw emotion vocabulary has eight ordered emotions', () {
    expect(RawEmotion.values.map((emotion) => emotion.label).toList(), [
      'Anxious',
      'Frustrated',
      'Drained',
      'Sad',
      'Neutral',
      'Calm',
      'Clear',
      'Energized',
    ]);
    for (var index = 1; index < RawEmotion.values.length; index++) {
      expect(
        RawEmotion.values[index].valence,
        greaterThanOrEqualTo(RawEmotion.values[index - 1].valence),
      );
    }
    expect(RawEmotion.anxious.valence, lessThan(RawEmotion.neutral.valence));
    expect(RawEmotion.neutral.valence, lessThan(RawEmotion.energized.valence));
  });

  test('parses canonical, label, and legacy vent emotion words', () {
    expect(RawEmotion.tryParse('Calm'), RawEmotion.calm);
    expect(RawEmotion.tryParse('energized'), RawEmotion.energized);
    expect(RawEmotion.tryParse('heavy'), RawEmotion.drained);
    expect(RawEmotion.tryParse('foggy'), RawEmotion.drained);
    expect(RawEmotion.tryParse('angry'), RawEmotion.frustrated);
    expect(RawEmotion.tryParse('anxious'), RawEmotion.anxious);
    expect(RawEmotion.tryParse('not-an-emotion'), isNull);
    expect(RawEmotion.tryParse(null), isNull);
  });

  test('legacy temperature 1..5 maps to backfilled emotions', () {
    expect(legacyTemperatureToEmotion(1), RawEmotion.anxious);
    expect(legacyTemperatureToEmotion(2), RawEmotion.drained);
    expect(legacyTemperatureToEmotion(3), RawEmotion.neutral);
    expect(legacyTemperatureToEmotion(4), RawEmotion.calm);
    expect(legacyTemperatureToEmotion(5), RawEmotion.energized);
  });

  test('unified vent labels resolve legacy words', () {
    expect(ventEmotionLabel('anxious'), 'Anxious');
    expect(ventEmotionLabel('heavy'), 'Drained');
    expect(ventEmotionLabel(''), 'Drained');
    expect(VentMode.fromWire('burn'), VentMode.vent);
    expect(VentMode.fromWire('seal'), VentMode.vent);
    expect(VentMode.fromWire('vent'), VentMode.vent);
    expect(VentMode.fromWire('none'), VentMode.none);
  });
}
