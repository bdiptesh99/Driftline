import 'package:drift/drift.dart';

/// Append-only raw thought vault. Derived inference lives in separate tables.
///
/// `content` and `content_hash` are null for vented thoughts. A released vent
/// never stores literal text anywhere; the legacy `sealed_vent_text` table is
/// retained only so old local rows survive migration without data loss.
@DataClassName('ThoughtRow')
class Thoughts extends Table {
  TextColumn get id => text()();
  TextColumn get content => text().nullable()();
  TextColumn get contentHash => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get source => text()();
  IntColumn get temperature => integer().nullable()();
  TextColumn get ventMode => text().withDefault(const Constant('none'))();

  /// Unified raw emotion wire value (see `RawEmotion`).
  TextColumn get emotion => text().nullable()();

  /// `inferred` or `user_override`; user overrides are never overwritten.
  TextColumn get emotionOrigin => text().nullable()();
  RealColumn get emotionConfidence => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (vent_mode IN ('none', 'vent'))",
    'CHECK (temperature IS NULL OR (temperature BETWEEN 1 AND 5))',
    'CHECK (emotion IS NULL OR emotion IN '
        "('anxious', 'frustrated', 'drained', 'sad', 'neutral', 'calm', 'clear', 'energized'))",
    'CHECK (emotion_origin IS NULL OR emotion_origin IN '
        "('inferred', 'user_override'))",
  ];
}

@DataClassName('VentPulseRow')
class VentPulses extends Table {
  TextColumn get thoughtId => text().references(Thoughts, #id)();
  DateTimeColumn get pulseAt => dateTime()();
  TextColumn get emotion => text()();
  RealColumn get intensityBoost => real()();

  @override
  Set<Column> get primaryKey => {thoughtId};

  @override
  List<String> get customConstraints => [
    'CHECK (intensity_boost >= 0 AND intensity_boost <= 1)',
  ];
}

/// Hidden local layer for legacy sealed vents. Never shown in lenses or
/// exported, and Phase 1.5 never writes new rows here.
@DataClassName('SealedVentTextRow')
class SealedVentTexts extends Table {
  TextColumn get thoughtId => text().references(Thoughts, #id)();
  TextColumn get sealedContent => text()();
  TextColumn get contentHash => text()();
  DateTimeColumn get sealedAt => dateTime()();

  @override
  String get tableName => 'sealed_vent_text';

  @override
  Set<Column> get primaryKey => {thoughtId};
}

class ThoughtDerived extends Table {
  TextColumn get thoughtId => text().references(Thoughts, #id)();
  TextColumn get state => text()();
  TextColumn get stateOrigin => text()();
  RealColumn get stateConfidence => real().nullable()();
  RealColumn get inferredTemperature => real().nullable()();
  TextColumn get inferenceVersion => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {thoughtId};

  @override
  List<String> get customConstraints => [
    "CHECK (state IN ('spark', 'tension', 'anchor', 'decision'))",
    "CHECK (state_origin IN ('inferred', 'user'))",
  ];
}

@DataClassName('ThoughtEmbeddingRow')
class ThoughtEmbeddings extends Table {
  TextColumn get thoughtId => text().references(Thoughts, #id)();
  TextColumn get modelName => text()();
  TextColumn get embeddingVersion => text()();
  IntColumn get dimensions => integer()();
  BlobColumn get vector => blob()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {thoughtId, modelName, embeddingVersion};
}

@DataClassName('EdgeRow')
class Edges extends Table {
  TextColumn get id => text()();
  @ReferenceName('outgoingEdges')
  TextColumn get fromThoughtId => text().references(Thoughts, #id)();
  @ReferenceName('incomingEdges')
  TextColumn get toThoughtId => text().references(Thoughts, #id)();
  TextColumn get kind => text()();
  TextColumn get status => text()();
  TextColumn get method => text()();
  RealColumn get confidence => real()();
  TextColumn get inferenceVersion => text()();
  TextColumn get reason => text()();
  TextColumn get evidenceJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get decidedAt => dateTime().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {fromThoughtId, toThoughtId, kind},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (from_thought_id <> to_thought_id)',
    "CHECK (kind IN ('echoes', 'pulls_toward', 'rubs_against', 'steadies'))",
    "CHECK (status IN ('suggested', 'accepted', 'rejected'))",
    'CHECK (confidence >= 0 AND confidence <= 1)',
  ];
}

@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Optional user-chosen cluster names that override inferred labels.
@DataClassName('ClusterLabelRow')
class ClusterLabels extends Table {
  TextColumn get clusterId => text()();
  TextColumn get label => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {clusterId};
}
