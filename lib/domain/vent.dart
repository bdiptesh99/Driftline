import 'dart:math' as math;

/// Vent is opt-in and off by default.
enum VentMode {
  none('none'),
  burn('burn'),
  seal('seal');

  const VentMode(this.wire);
  final String wire;

  static VentMode fromWire(String value) =>
      VentMode.values.firstWhere((mode) => mode.wire == value);
}

const List<String> ventEmotionOptions = [
  'heavy',
  'anxious',
  'angry',
  'foggy',
  'restless',
  'tender',
];

String ventEmotionLabel(String emotion) {
  if (emotion.isEmpty) return 'Heavy';
  return emotion[0].toUpperCase() + emotion.substring(1);
}

/// Pulse metadata kept for a vented thought.
///
/// A burned vent stores only this pulse — never the literal text.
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

/// Draft pulse computed in memory before the raw text is discarded or sealed.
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
};

/// Derives a deterministic pulse from content held only in memory.
///
/// The raw text is never persisted by this function. The caller is expected to
/// pass only the returned [VentPulseDraft] to a burn flow.
VentPulseDraft deriveVentPulse(String content, {String? emotion}) {
  final text = content.toLowerCase();
  final cueHits = _negativeCues.where(text.contains).length;
  final exclamations = '!'.allMatches(content).length;
  final intensity =
      (0.35 + 0.10 * math.min(cueHits, 4) + 0.05 * math.min(exclamations, 3))
          .clamp(0.2, 0.95);
  final resolvedEmotion = (emotion == null || emotion.trim().isEmpty)
      ? _guessEmotion(text)
      : emotion.trim().toLowerCase();
  return VentPulseDraft(
    emotion: resolvedEmotion,
    intensityBoost: double.parse(intensity.toStringAsFixed(2)),
  );
}

String _guessEmotion(String lowercaseText) {
  if (lowercaseText.contains('anxi') ||
      lowercaseText.contains('worr') ||
      lowercaseText.contains('fear') ||
      lowercaseText.contains('dread')) {
    return 'anxious';
  }
  if (lowercaseText.contains('angry') ||
      lowercaseText.contains('furious') ||
      lowercaseText.contains('hate')) {
    return 'angry';
  }
  if (lowercaseText.contains('fog') ||
      lowercaseText.contains('stuck') ||
      lowercaseText.contains('tired')) {
    return 'foggy';
  }
  if (lowercaseText.contains('restless') ||
      lowercaseText.contains('can\'t') ||
      lowercaseText.contains('cannot')) {
    return 'restless';
  }
  return 'heavy';
}
