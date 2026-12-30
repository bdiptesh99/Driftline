import 'dart:math' as math;

import 'emotion.dart';

/// Vent is opt-in and off by default. Phase 1.5 uses one unified release mode;
/// legacy `burn`/`seal` wire values decode to [vent] during migration and sync.
enum VentMode {
  none('none'),
  vent('vent');

  const VentMode(this.wire);
  final String wire;

  static VentMode fromWire(String? value) {
    switch (value) {
      case 'burn':
      case 'seal':
      case 'vent':
        return VentMode.vent;
      case 'none':
      default:
        return VentMode.none;
    }
  }
}

const List<String> ventEmotionOptions = [
  'anxious',
  'frustrated',
  'drained',
  'sad',
  'neutral',
  'calm',
  'clear',
  'energized',
];

String ventEmotionLabel(String emotion) {
  final parsed = RawEmotion.tryParse(emotion);
  if (parsed != null) return parsed.label;
  if (emotion.trim().isEmpty) return RawEmotion.drained.label;
  final value = emotion.trim();
  return value[0].toUpperCase() + value.substring(1);
}

/// Pulse metadata kept for a vented thought.
///
/// A released vent stores only this pulse — never the literal text.
class VentPulse {
  const VentPulse({
    required this.thoughtId,
    required this.pulseAt,
    required this.emotion,
    required this.intensityBoost,
  });

  final String thoughtId;
  final DateTime pulseAt;
  final String emotion;
  final double intensityBoost;
}

/// Draft pulse computed in memory before the raw text is discarded.
class VentPulseDraft {
  const VentPulseDraft({required this.emotion, required this.intensityBoost});

  final String emotion;
  final double intensityBoost;
}

const Set<String> _negativeCues = {
  'worr',
  'anxi',
  'stuck',
  'fog',
  'overwhelm',
  'dread',
  'stress',
  'fear',
  'tense',
  'tired',
  'heavy',
  'angry',
  'furious',
  'hate',
  'can\'t',
  'cannot',
  'unbearable',
  'exhaust',
  'sad',
  'lonely',
};

/// Derives a deterministic pulse from content held only in memory.
///
/// The raw text is never persisted by this function. The caller is expected to
/// pass only the returned [VentPulseDraft] to a release flow.
VentPulseDraft deriveVentPulse(String content, {String? emotion}) {
  final text = content.toLowerCase();
  final cueHits = _negativeCues.where(text.contains).length;
  final exclamations = '!'.allMatches(content).length;
  final intensity =
      (0.35 + 0.10 * math.min(cueHits, 4) + 0.05 * math.min(exclamations, 3))
          .clamp(0.2, 0.95);
  final resolved =
      RawEmotion.tryParse(emotion)?.wire ?? _guessEmotion(text).wire;
  return VentPulseDraft(
    emotion: resolved,
    intensityBoost: double.parse(intensity.toStringAsFixed(2)),
  );
}

RawEmotion _guessEmotion(String lowercaseText) {
  if (lowercaseText.contains('anxi') ||
      lowercaseText.contains('worr') ||
      lowercaseText.contains('fear') ||
      lowercaseText.contains('dread') ||
      lowercaseText.contains('panic')) {
    return RawEmotion.anxious;
  }
  if (lowercaseText.contains('angry') ||
      lowercaseText.contains('furious') ||
      lowercaseText.contains('hate') ||
      lowercaseText.contains('frustrat') ||
      lowercaseText.contains('annoy')) {
    return RawEmotion.frustrated;
  }
  if (lowercaseText.contains('sad') ||
      lowercaseText.contains('lonely') ||
      lowercaseText.contains('grief') ||
      lowercaseText.contains('hurt')) {
    return RawEmotion.sad;
  }
  if (lowercaseText.contains('fog') ||
      lowercaseText.contains('stuck') ||
      lowercaseText.contains('tired') ||
      lowercaseText.contains('drain') ||
      lowercaseText.contains('exhaust') ||
      lowercaseText.contains('heavy')) {
    return RawEmotion.drained;
  }
  if (lowercaseText.contains('calm') ||
      lowercaseText.contains('steady') ||
      lowercaseText.contains('peace')) {
    return RawEmotion.calm;
  }
  if (lowercaseText.contains('clear') || lowercaseText.contains('focus')) {
    return RawEmotion.clear;
  }
  if (lowercaseText.contains('excit') ||
      lowercaseText.contains('energy') ||
      lowercaseText.contains('energiz')) {
    return RawEmotion.energized;
  }
  return RawEmotion.neutral;
}
