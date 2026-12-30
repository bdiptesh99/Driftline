/// Unified eight-value raw emotion vocabulary used by capture, inference,
/// lenses and sync.
///
/// [valence] is ordered from cool/heavy (1.0) through neutral (3.0) to
/// warm/steady (5.0), feeding the Temperature lens without exposing numeric
/// 1-5 ratings in the capture UI.
enum RawEmotion {
  anxious('anxious', 'Anxious', 1.0, 0.15),
  frustrated('frustrated', 'Frustrated', 1.4, 0.25),
  drained('drained', 'Drained', 1.8, 0.15),
  sad('sad', 'Sad', 2.2, 0.20),
  neutral('neutral', 'Neutral', 3.0, 0.50),
  calm('calm', 'Calm', 4.0, 0.85),
  clear('clear', 'Clear', 4.5, 0.80),
  energized('energized', 'Energized', 5.0, 0.95);

  const RawEmotion(this.wire, this.label, this.valence, this.warmth);

  final String wire;
  final String label;
  final double valence;
  final double warmth;

  static const Map<String, RawEmotion> _aliases = {
    'anxious': RawEmotion.anxious,
    'anxiety': RawEmotion.anxious,
    'worried': RawEmotion.anxious,
    'frustrated': RawEmotion.frustrated,
    'angry': RawEmotion.frustrated,
    'irritated': RawEmotion.frustrated,
    'drained': RawEmotion.drained,
    'heavy': RawEmotion.drained,
    'foggy': RawEmotion.drained,
    'tired': RawEmotion.drained,
    'sad': RawEmotion.sad,
    'tender': RawEmotion.sad,
    'neutral': RawEmotion.neutral,
    'numb': RawEmotion.neutral,
    'calm': RawEmotion.calm,
    'steady': RawEmotion.calm,
    'clear': RawEmotion.clear,
    'focused': RawEmotion.clear,
    'energized': RawEmotion.energized,
    'restless': RawEmotion.energized,
    'excited': RawEmotion.energized,
  };

  static RawEmotion? tryParse(String? value) {
    if (value == null) return null;
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    return _aliases[normalized];
  }

  static RawEmotion parse(
    String? value, {
    RawEmotion fallback = RawEmotion.neutral,
  }) {
    return tryParse(value) ?? fallback;
  }
}

RawEmotion legacyTemperatureToEmotion(int? temperature) {
  switch (temperature) {
    case 1:
      return RawEmotion.anxious;
    case 2:
      return RawEmotion.drained;
    case 3:
      return RawEmotion.neutral;
    case 4:
      return RawEmotion.calm;
    case 5:
      return RawEmotion.energized;
    default:
      return RawEmotion.neutral;
  }
}

/// Best-effort legacy numeric temperature view for older lenses/imports.
int legacyEmotionTemperature(RawEmotion emotion) {
  switch (emotion) {
    case RawEmotion.anxious:
      return 1;
    case RawEmotion.frustrated:
    case RawEmotion.drained:
    case RawEmotion.sad:
      return 2;
    case RawEmotion.neutral:
      return 3;
    case RawEmotion.calm:
    case RawEmotion.clear:
      return 4;
    case RawEmotion.energized:
      return 5;
  }
}

enum EmotionOrigin {
  inferred('inferred'),
  user('user_override');

  const EmotionOrigin(this.wire);
  final String wire;

  static EmotionOrigin fromWire(String? value) {
    if (value == 'user' || value == 'user_override') {
      return EmotionOrigin.user;
    }
    return EmotionOrigin.inferred;
  }
}
