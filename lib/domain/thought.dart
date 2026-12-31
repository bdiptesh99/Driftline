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

  static ThoughtState? tryParse(String? value) {
    if (value == null) return null;
    for (final state in ThoughtState.values) {
      if (state.wire == value) return state;
    }
    return null;
  }
}

enum ReviewStatus {
  unreviewed('unreviewed'),
  reviewed('reviewed');

  const ReviewStatus(this.wire);
  final String wire;

  static ReviewStatus fromWire(String? value) => ReviewStatus.values.firstWhere(
    (status) => status.wire == value,
    orElse: () => ReviewStatus.unreviewed,
  );
}

enum ParkStatus {
  none('none'),
  parked('parked'),
  archivedFaded('archived_faded'),
  promoted('promoted');

  const ParkStatus(this.wire);
  final String wire;

  static ParkStatus fromWire(String? value) => ParkStatus.values.firstWhere(
    (status) => status.wire == value,
    orElse: () => ParkStatus.none,
  );
}

enum LookbackOutcome {
  faded('faded'),
  stillActive('still_active'),
  resolved('resolved');

  const LookbackOutcome(this.wire);
  final String wire;

  static LookbackOutcome fromWire(String value) =>
      LookbackOutcome.values.firstWhere((outcome) => outcome.wire == value);
}

/// A 7-day snooze/dismissal for one cluster loop.
class LoopSnooze {
  const LoopSnooze({
    required this.clusterKey,
    required this.snoozedUntil,
    required this.updatedAt,
  });

  final String clusterKey;
  final DateTime snoozedUntil;
  final DateTime updatedAt;
}

/// A 7-day lookback check-in for a cluster or thought.
class LookbackCheckIn {
  const LookbackCheckIn({
    required this.id,
    required this.targetId,
    required this.outcome,
    required this.checkedAt,
  });

  final String id;
  final String targetId;
  final LookbackOutcome outcome;
  final DateTime checkedAt;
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
    this.inferredEmotion,
    this.inferredState,
    this.userEmotion,
    this.userState,
    this.reviewedAt,
    this.reviewStatus = ReviewStatus.unreviewed,
    this.parkedUntil,
    this.parkStatus = ParkStatus.none,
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

  /// Blind-until-reviewed algorithmic guesses (never user choices).
  final RawEmotion? inferredEmotion;
  final ThoughtState? inferredState;

  /// Authoritative user choices from a blind review, if reviewed.
  final RawEmotion? userEmotion;
  final ThoughtState? userState;
  final DateTime? reviewedAt;
  final ReviewStatus reviewStatus;

  /// Park lifecycle.
  final DateTime? parkedUntil;
  final ParkStatus parkStatus;

  bool get isVent => ventMode != VentMode.none;
  bool get isUserState => stateOrigin == StateOrigin.user;
  bool get isUserEmotion => emotionOrigin == EmotionOrigin.user;

  /// Parked and faded thoughts keep their provenance but stay out of the
  /// active lenses and inference graph until unpacked.
  bool get isParked => parkStatus == ParkStatus.parked;
  bool get isArchivedFaded => parkStatus == ParkStatus.archivedFaded;
  bool get isParkedOrFaded => isParked || isArchivedFaded;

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
    RawEmotion? inferredEmotion,
    bool clearInferredEmotion = false,
    ThoughtState? inferredState,
    bool clearInferredState = false,
    RawEmotion? userEmotion,
    bool clearUserEmotion = false,
    ThoughtState? userState,
    bool clearUserState = false,
    DateTime? reviewedAt,
    bool clearReviewedAt = false,
    ReviewStatus? reviewStatus,
    DateTime? parkedUntil,
    bool clearParkedUntil = false,
    ParkStatus? parkStatus,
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
      inferredEmotion: clearInferredEmotion
          ? null
          : (inferredEmotion ?? this.inferredEmotion),
      inferredState: clearInferredState
          ? null
          : (inferredState ?? this.inferredState),
      userEmotion: clearUserEmotion ? null : (userEmotion ?? this.userEmotion),
      userState: clearUserState ? null : (userState ?? this.userState),
      reviewedAt: clearReviewedAt ? null : (reviewedAt ?? this.reviewedAt),
      reviewStatus: reviewStatus ?? this.reviewStatus,
      parkedUntil: clearParkedUntil ? null : (parkedUntil ?? this.parkedUntil),
      parkStatus: parkStatus ?? this.parkStatus,
    );
  }
}

class ThoughtNotFound implements Exception {
  const ThoughtNotFound(this.id);
  final String id;

  @override
  String toString() => 'Thought not found: $id';
}
