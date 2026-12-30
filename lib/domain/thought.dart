import 'emotion.dart';
import 'vent.dart';

enum ThoughtState {
  spark('spark', 'Spark', 'open, curious, unfinished'),
  tension('tension', 'Tension', 'friction, worry, unresolved'),
  anchor('anchor', 'Anchor', 'grounded, steady, clear'),
  decision('decision', 'Decision', 'crystallized direction');

  const ThoughtState(this.wire, this.label, this.blurb);
  final String wire;
  final String label;
  final String blurb;

  static ThoughtState fromWire(String value) =>
      ThoughtState.values.firstWhere((state) => state.wire == value);
}

enum StateOrigin {
  inferred('inferred'),
  user('user');

  const StateOrigin(this.wire);
  final String wire;

  static StateOrigin fromWire(String value) =>
      StateOrigin.values.firstWhere((origin) => origin.wire == value);
}

enum ThoughtSource {
  capture('capture'),
  import('import'),
  fixture('fixture');

  const ThoughtSource(this.wire);
  final String wire;

  static ThoughtSource fromWire(String value) => ThoughtSource.values
      .firstWhere((source) => source.wire == value, orElse: () => capture);
}

/// A raw thought joined with its derived inference state and pulse metadata.
///
/// For released vents [content] is null, so normal reads never expose raw
/// vented text.
class Thought {
  const Thought({
    required this.id,
    required this.content,
    required this.contentHash,
    required this.createdAt,
    required this.updatedAt,
    required this.isDeleted,
    required this.source,
    required this.temperature,
    required this.ventMode,
    required this.state,
    required this.stateOrigin,
    required this.stateConfidence,
    required this.inferredTemperature,
    required this.inferenceVersion,
    required this.stateUpdatedAt,
    this.emotion = RawEmotion.neutral,
    this.emotionOrigin = EmotionOrigin.inferred,
    this.emotionConfidence,
    this.pulse,
  });

  final String id;
  final String? content;
  final String? contentHash;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final ThoughtSource source;
  final int? temperature;
  final VentMode ventMode;
  final RawEmotion emotion;
  final EmotionOrigin emotionOrigin;
  final double? emotionConfidence;

  final ThoughtState state;
  final StateOrigin stateOrigin;
  final double? stateConfidence;
  final double? inferredTemperature;
  final String inferenceVersion;
  final DateTime? stateUpdatedAt;
  final VentPulse? pulse;

  bool get isVent => ventMode != VentMode.none;
  bool get isUserState => stateOrigin == StateOrigin.user;
  bool get isUserEmotion => emotionOrigin == EmotionOrigin.user;

  String get displayContent {
    if (content != null) return content!;
    if (isVent) {
      final pulseEmotion = RawEmotion.tryParse(pulse?.emotion) ?? emotion;
      return 'Released vent · ${pulseEmotion.label} pulse';
    }
    return '';
  }

  /// Text safe to show as a compact card or preview.
  String get preview {
    final text = displayContent.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= 120) return text;
    return '${text.substring(0, 117)}…';
  }

  Thought copyWith({
    String? content,
    String? contentHash,
    DateTime? updatedAt,
    bool? isDeleted,
    ThoughtSource? source,
    int? temperature,
    bool clearTemperature = false,
    VentMode? ventMode,
    ThoughtState? state,
    StateOrigin? stateOrigin,
    double? stateConfidence,
    bool clearStateConfidence = false,
    double? inferredTemperature,
    String? inferenceVersion,
    DateTime? stateUpdatedAt,
    RawEmotion? emotion,
    EmotionOrigin? emotionOrigin,
    double? emotionConfidence,
    bool clearEmotionConfidence = false,
    VentPulse? pulse,
  }) {
    return Thought(
      id: id,
      content: content ?? this.content,
      contentHash: contentHash ?? this.contentHash,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      source: source ?? this.source,
      temperature: clearTemperature ? null : (temperature ?? this.temperature),
      ventMode: ventMode ?? this.ventMode,
      emotion: emotion ?? this.emotion,
      emotionOrigin: emotionOrigin ?? this.emotionOrigin,
      emotionConfidence: clearEmotionConfidence
          ? null
          : (emotionConfidence ?? this.emotionConfidence),
      state: state ?? this.state,
      stateOrigin: stateOrigin ?? this.stateOrigin,
      stateConfidence: clearStateConfidence
          ? null
          : (stateConfidence ?? this.stateConfidence),
      inferredTemperature: inferredTemperature ?? this.inferredTemperature,
      inferenceVersion: inferenceVersion ?? this.inferenceVersion,
      stateUpdatedAt: stateUpdatedAt ?? this.stateUpdatedAt,
      pulse: pulse ?? this.pulse,
    );
  }
}

class ThoughtNotFound implements Exception {
  const ThoughtNotFound(this.id);
  final String id;

  @override
  String toString() => 'Thought not found: $id';
}
