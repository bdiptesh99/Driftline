import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../core/ids.dart';
import '../../domain/edge.dart';
import '../../domain/emotion.dart';
import '../../domain/thought.dart';
import '../../domain/vent.dart';
import '../../inference/deterministic_embeddings.dart';
import '../db/app_database.dart';
import '../db/conversions.dart';
import '../db/daos/derived_dao.dart';
import '../db/daos/edges_dao.dart';
import '../db/daos/thoughts_dao.dart';

/// Append-only raw thought vault plus its vent and derived companions.
///
/// Vent privacy is enforced here: released vents never accept or persist
/// literal text. The legacy `sealed_vent_text` table is retained dormant for
/// zero-data-loss migration and is never written by Phase 1.5 flows.
class ThoughtRepository {
  ThoughtRepository(this.db, this.clock)
    : _thoughts = ThoughtsDao(db),
      _derived = DerivedDao(db),
      _edges = EdgesDao(db);

  final AppDatabase db;
  final Clock clock;
  final ThoughtsDao _thoughts;
  final DerivedDao _derived;
  final EdgesDao _edges;

  EdgesDao get edgesDao => _edges;

  Future<Thought?> findThought(String id, {bool includeDeleted = false}) async {
    final row = await _thoughts.findThought(id);
    if (row == null) return null;
    if (row.isDeleted && !includeDeleted) return null;
    final derived = await _derived.findDerived(id);
    if (derived == null) return null;
    final pulse = await _thoughts.findPulse(id);
    return thoughtFromRows(row: row, derived: derived, pulse: pulse);
  }

  Future<Thought> getThought(String id, {bool includeDeleted = false}) async {
    final thought = await findThought(id, includeDeleted: includeDeleted);
    if (thought == null) throw ThoughtNotFound(id);
    return thought;
  }

  Future<List<Thought>> listThoughts({
    DateTime? since,
    DateTime? until,
    bool includeDeleted = false,
  }) async {
    final rows = await _thoughts.listThoughts(
      since: since,
      until: until,
      includeDeleted: includeDeleted,
    );
    if (rows.isEmpty) return [];
    final derived = await _derived.allDerived();
    final pulses = await _thoughts.allPulses();
    final result = <Thought>[];
    for (final row in rows) {
      final derivedRow = derived[row.id];
      if (derivedRow == null) continue;
      result.add(
        thoughtFromRows(row: row, derived: derivedRow, pulse: pulses[row.id]),
      );
    }
    return result;
  }

  Future<int> countActiveThoughts() => _thoughts.countActiveThoughts();

  /// Inserts a regular (non-vent) thought. Raw text is normalized and hashed.
  Future<Thought> insertRawThought({
    String? id,
    required String content,
    required ThoughtState state,
    StateOrigin stateOrigin = StateOrigin.inferred,
    double? stateConfidence,
    required double? inferredTemperature,
    required String inferenceVersion,
    required DateTime createdAt,
    DateTime? updatedAt,
    DateTime? stateUpdatedAt,
    int? temperature,
    RawEmotion? emotion,
    EmotionOrigin? emotionOrigin,
    double? emotionConfidence,
    ThoughtSource source = ThoughtSource.capture,
    bool isDeleted = false,
    ParkStatus parkStatus = ParkStatus.none,
    DateTime? parkedUntil,
  }) async {
    final clean = validateThoughtContent(content);
    validateTemperature(temperature);
    final thoughtId = id ?? newUuid();
    final created = ensureUtc(createdAt);
    final updated = ensureUtc(updatedAt ?? created);
    final stateAt = ensureUtc(stateUpdatedAt ?? updated);
    final parked = parkedUntil == null ? null : ensureUtc(parkedUntil);
    final resolvedEmotion = emotion ?? legacyTemperatureToEmotion(temperature);
    final resolvedOrigin =
        emotionOrigin ??
        (temperature != null && emotion == null
            ? EmotionOrigin.user
            : EmotionOrigin.inferred);

    await db.transaction(() async {
      await _thoughts.insertThought(
        ThoughtsCompanion.insert(
          id: thoughtId,
          content: Value(clean),
          contentHash: Value(contentHash(clean)),
          createdAt: created,
          updatedAt: updated,
          isDeleted: Value(isDeleted),
          source: source.wire,
          temperature: Value(temperature),
          ventMode: Value(VentMode.none.wire),
          emotion: Value(resolvedEmotion.wire),
          emotionOrigin: Value(resolvedOrigin.wire),
          emotionConfidence: Value(emotionConfidence),
          inferredEmotion: Value(resolvedEmotion.wire),
          inferredState: Value(state.wire),
          reviewStatus: const Value('unreviewed'),
          parkStatus: Value(parkStatus.wire),
          parkedUntil: Value(parked),
        ),
      );
      await _derived.insertDerived(
        ThoughtDerivedCompanion.insert(
          thoughtId: thoughtId,
          state: state.wire,
          stateOrigin: stateOrigin.wire,
          stateConfidence: Value(stateConfidence),
          inferredTemperature: Value(inferredTemperature),
          inferenceVersion: inferenceVersion,
          updatedAt: stateAt,
        ),
      );
    });
    return getThought(thoughtId, includeDeleted: true);
  }

  /// Inserts a released vent: pulse metadata only, never literal text.
  Future<Thought> insertReleasedVent({
    String? id,
    required VentPulseDraft pulse,
    RawEmotion? emotion,
    EmotionOrigin emotionOrigin = EmotionOrigin.inferred,
    double? emotionConfidence,
    required ThoughtState state,
    StateOrigin stateOrigin = StateOrigin.inferred,
    double? stateConfidence,
    required double? inferredTemperature,
    required String inferenceVersion,
    required DateTime createdAt,
    DateTime? pulseAt,
    DateTime? stateUpdatedAt,
    int? temperature,
    ThoughtSource source = ThoughtSource.capture,
    ParkStatus parkStatus = ParkStatus.none,
    DateTime? parkedUntil,
  }) async {
    validateTemperature(temperature);
    final thoughtId = id ?? newUuid();
    final created = ensureUtc(createdAt);
    final resolvedPulseAt = ensureUtc(pulseAt ?? created);
    final stateAt = ensureUtc(stateUpdatedAt ?? created);
    final parked = parkedUntil == null ? null : ensureUtc(parkedUntil);
    final pulseEmotion =
        RawEmotion.tryParse(pulse.emotion) ?? emotion ?? RawEmotion.neutral;
    final resolvedEmotion = emotion ?? pulseEmotion;

    await db.transaction(() async {
      await _thoughts.insertThought(
        ThoughtsCompanion.insert(
          id: thoughtId,
          content: const Value(null),
          contentHash: const Value(null),
          createdAt: created,
          updatedAt: created,
          isDeleted: const Value(false),
          source: source.wire,
          temperature: Value(temperature),
          ventMode: Value(VentMode.vent.wire),
          emotion: Value(resolvedEmotion.wire),
          emotionOrigin: Value(emotionOrigin.wire),
          emotionConfidence: Value(emotionConfidence),
          inferredEmotion: Value(resolvedEmotion.wire),
          inferredState: Value(state.wire),
          reviewStatus: const Value('unreviewed'),
          parkStatus: Value(parkStatus.wire),
          parkedUntil: Value(parked),
        ),
      );
      await _thoughts.insertPulse(
        VentPulsesCompanion.insert(
          thoughtId: thoughtId,
          pulseAt: resolvedPulseAt,
          emotion: pulseEmotion.wire,
          intensityBoost: pulse.intensityBoost,
        ),
      );
      await _derived.insertDerived(
        ThoughtDerivedCompanion.insert(
          thoughtId: thoughtId,
          state: state.wire,
          stateOrigin: stateOrigin.wire,
          stateConfidence: Value(stateConfidence),
          inferredTemperature: Value(inferredTemperature),
          inferenceVersion: inferenceVersion,
          updatedAt: stateAt,
        ),
      );
    });
    return getThought(thoughtId, includeDeleted: true);
  }

  /// Inserts an imported vent stub without literal text.
  Future<Thought> insertImportedVentStub({
    required String id,
    required VentMode ventMode,
    required VentPulseDraft? pulse,
    RawEmotion? emotion,
    EmotionOrigin emotionOrigin = EmotionOrigin.inferred,
    double? emotionConfidence,
    required ThoughtState state,
    StateOrigin stateOrigin = StateOrigin.inferred,
    double? stateConfidence,
    required double? inferredTemperature,
    required String inferenceVersion,
    required DateTime createdAt,
    required DateTime updatedAt,
    required bool isDeleted,
    DateTime? pulseAt,
    DateTime? stateUpdatedAt,
    int? temperature,
    ThoughtSource source = ThoughtSource.import,
  }) async {
    assert(ventMode != VentMode.none);
    validateTemperature(temperature);
    final created = ensureUtc(createdAt);
    final updated = ensureUtc(updatedAt);
    final resolvedPulseAt = ensureUtc(pulseAt ?? created);
    final stateAt = ensureUtc(stateUpdatedAt ?? updated);
    final resolvedEmotion =
        emotion ??
        RawEmotion.tryParse(pulse?.emotion) ??
        legacyTemperatureToEmotion(temperature);

    await db.transaction(() async {
      await _thoughts.insertThought(
        ThoughtsCompanion.insert(
          id: id,
          content: const Value(null),
          contentHash: const Value(null),
          createdAt: created,
          updatedAt: updated,
          isDeleted: Value(isDeleted),
          source: source.wire,
          temperature: Value(temperature),
          ventMode: Value(VentMode.vent.wire),
          emotion: Value(resolvedEmotion.wire),
          emotionOrigin: Value(emotionOrigin.wire),
          emotionConfidence: Value(emotionConfidence),
          inferredEmotion: Value(resolvedEmotion.wire),
          inferredState: Value(state.wire),
          reviewStatus: const Value('unreviewed'),
          parkStatus: const Value('none'),
        ),
      );
      if (pulse != null) {
        await _thoughts.insertPulse(
          VentPulsesCompanion.insert(
            thoughtId: id,
            pulseAt: resolvedPulseAt,
            emotion: RawEmotion.parse(pulse.emotion).wire,
            intensityBoost: pulse.intensityBoost,
          ),
        );
      }
      await _derived.insertDerived(
        ThoughtDerivedCompanion.insert(
          thoughtId: id,
          state: state.wire,
          stateOrigin: stateOrigin.wire,
          stateConfidence: Value(stateConfidence),
          inferredTemperature: Value(inferredTemperature),
          inferenceVersion: inferenceVersion,
          updatedAt: stateAt,
        ),
      );
    });
    return getThought(id, includeDeleted: true);
  }

  /// User override: origin becomes `user` and is protected from inference.
  Future<Thought> updateThoughtState(String id, ThoughtState state) async {
    final now = clock.now();
    await db.transaction(() async {
      final thought = await _thoughts.findThought(id);
      if (thought == null) throw ThoughtNotFound(id);
      final existing = await _derived.findDerived(id);
      if (existing == null) {
        await _derived.insertDerived(
          ThoughtDerivedCompanion.insert(
            thoughtId: id,
            state: state.wire,
            stateOrigin: StateOrigin.user.wire,
            inferenceVersion: 'v0-rules-1',
            updatedAt: now,
          ),
        );
      } else {
        await _derived.updateDerived(
          id,
          ThoughtDerivedCompanion(
            state: Value(state.wire),
            stateOrigin: Value(StateOrigin.user.wire),
            stateConfidence: const Value(null),
            updatedAt: Value(now),
          ),
        );
      }
    });
    return getThought(id);
  }

  /// Inference may refresh inferred states only; user overrides are immutable.
  Future<Thought> updateInferredState(
    String id,
    ThoughtState state,
    double confidence, {
    double? inferredTemperature,
    String? inferenceVersion,
    DateTime? now,
  }) async {
    final timestamp = ensureUtc(now ?? clock.now());
    final thought = await _thoughts.findThought(id);
    if (thought == null) throw ThoughtNotFound(id);
    final existing = await _derived.findDerived(id);
    if (existing == null) {
      await _derived.insertDerived(
        ThoughtDerivedCompanion.insert(
          thoughtId: id,
          state: state.wire,
          stateOrigin: StateOrigin.inferred.wire,
          stateConfidence: Value(confidence),
          inferredTemperature: Value(inferredTemperature),
          inferenceVersion: inferenceVersion ?? 'v0-rules-1',
          updatedAt: timestamp,
        ),
      );
      return getThought(id, includeDeleted: true);
    }
    if (existing.stateOrigin == StateOrigin.user.wire) {
      // User override wins; never mutate it from inference.
      return getThought(id, includeDeleted: true);
    }
    await _derived.updateDerived(
      id,
      ThoughtDerivedCompanion(
        state: Value(state.wire),
        stateConfidence: Value(confidence),
        inferredTemperature: Value(inferredTemperature),
        inferenceVersion: inferenceVersion == null
            ? const Value.absent()
            : Value(inferenceVersion),
        updatedAt: Value(timestamp),
      ),
    );
    return getThought(id, includeDeleted: true);
  }

  /// Applies a user state override during import only if newer or local is
  /// still inferred. Returns true when the override was applied.
  Future<bool> importUserStateOverride({
    required String thoughtId,
    required ThoughtState state,
    required DateTime updatedAt,
    required String inferenceVersion,
  }) async {
    final thought = await _thoughts.findThought(thoughtId);
    if (thought == null) return false;
    final existing = await _derived.findDerived(thoughtId);
    if (existing != null) {
      if (existing.stateOrigin == StateOrigin.user.wire &&
          !ensureUtc(updatedAt).isAfter(existing.updatedAt.toUtc())) {
        return false;
      }
    }
    final timestamp = ensureUtc(updatedAt);
    if (existing == null) {
      await _derived.insertDerived(
        ThoughtDerivedCompanion.insert(
          thoughtId: thoughtId,
          state: state.wire,
          stateOrigin: StateOrigin.user.wire,
          inferenceVersion: inferenceVersion,
          updatedAt: timestamp,
        ),
      );
    } else {
      await _derived.updateDerived(
        thoughtId,
        ThoughtDerivedCompanion(
          state: Value(state.wire),
          stateOrigin: Value(StateOrigin.user.wire),
          stateConfidence: const Value(null),
          inferenceVersion: Value(inferenceVersion),
          updatedAt: Value(timestamp),
        ),
      );
    }
    return true;
  }

  /// User emotion override: origin becomes `user_override` and is protected
  /// from later emotion inference.
  Future<Thought> updateThoughtEmotion(
    String id,
    RawEmotion emotion, {
    DateTime? now,
  }) async {
    final timestamp = ensureUtc(now ?? clock.now());
    final row = await _thoughts.findThought(id);
    if (row == null) throw ThoughtNotFound(id);
    await _thoughts.updateThought(
      id,
      ThoughtsCompanion(
        emotion: Value(emotion.wire),
        emotionOrigin: Value(EmotionOrigin.user.wire),
        emotionConfidence: const Value(null),
        updatedAt: Value(timestamp),
      ),
    );
    return getThought(id, includeDeleted: true);
  }

  /// Inference refreshes inferred emotions only; user overrides are immutable.
  Future<Thought> updateInferredEmotion(
    String id,
    RawEmotion emotion,
    double confidence, {
    DateTime? now,
  }) async {
    final row = await _thoughts.findThought(id);
    if (row == null) throw ThoughtNotFound(id);
    if (row.emotionOrigin == EmotionOrigin.user.wire) {
      return getThought(id, includeDeleted: true);
    }
    await _thoughts.updateThought(
      id,
      ThoughtsCompanion(
        emotion: Value(emotion.wire),
        emotionOrigin: Value(EmotionOrigin.inferred.wire),
        emotionConfidence: Value(confidence),
      ),
    );
    return getThought(id, includeDeleted: true);
  }

  /// Applies a synced user emotion override when it is newer than an existing
  /// local user override. Inferred local emotion is always replaceable.
  Future<bool> importUserEmotionOverride({
    required String thoughtId,
    required RawEmotion emotion,
    required DateTime updatedAt,
    DateTime? existingUpdatedAt,
  }) async {
    final row = await _thoughts.findThought(thoughtId);
    if (row == null) return false;
    final incoming = ensureUtc(updatedAt);
    final comparisonTime = existingUpdatedAt == null
        ? row.updatedAt.toUtc()
        : ensureUtc(existingUpdatedAt);
    if (row.emotionOrigin == EmotionOrigin.user.wire &&
        !incoming.isAfter(comparisonTime)) {
      return false;
    }
    final rawUpdatedAt = row.updatedAt.toUtc();
    final nextUpdatedAt = incoming.isAfter(rawUpdatedAt)
        ? incoming
        : rawUpdatedAt;
    await _thoughts.updateThought(
      thoughtId,
      ThoughtsCompanion(
        emotion: Value(emotion.wire),
        emotionOrigin: Value(EmotionOrigin.user.wire),
        emotionConfidence: const Value(null),
        updatedAt: Value(nextUpdatedAt),
      ),
    );
    return true;
  }

  /// Blind review: records the user's authoritative emotion/state in
  /// `user_*` (unconditionally overriding inference), marks the thought
  /// `reviewed`, and mirrors the choice into the legacy emotion/derived
  /// fields so existing reads stay consistent. Inference never touches
  /// `user_*`. Vents stay ephemeral â€” they have no text to review.
  Future<Thought> saveBlindReview(
    String id, {
    RawEmotion? emotion,
    ThoughtState? state,
    DateTime? now,
  }) async {
    if (emotion == null && state == null) {
      throw ArgumentError('saveBlindReview requires emotion and/or state');
    }
    final timestamp = ensureUtc(now ?? clock.now());
    await db.transaction(() async {
      final row = await _thoughts.findThought(id);
      if (row == null) throw ThoughtNotFound(id);
      await _thoughts.updateThought(
        id,
        ThoughtsCompanion(
          userEmotion: emotion == null
              ? const Value.absent()
              : Value(emotion.wire),
          userState: state == null ? const Value.absent() : Value(state.wire),
          reviewedAt: Value(timestamp),
          reviewStatus: const Value('reviewed'),
          updatedAt: Value(timestamp),
          emotion: emotion == null ? const Value.absent() : Value(emotion.wire),
          emotionOrigin: emotion == null
              ? const Value.absent()
              : Value(EmotionOrigin.user.wire),
          emotionConfidence: emotion == null
              ? const Value.absent()
              : const Value(null),
        ),
      );
      if (state != null) {
        final existing = await _derived.findDerived(id);
        if (existing == null) {
          await _derived.insertDerived(
            ThoughtDerivedCompanion.insert(
              thoughtId: id,
              state: state.wire,
              stateOrigin: StateOrigin.user.wire,
              inferenceVersion: 'v0-rules-1',
              updatedAt: timestamp,
            ),
          );
        } else {
          await _derived.updateDerived(
            id,
            ThoughtDerivedCompanion(
              state: Value(state.wire),
              stateOrigin: Value(StateOrigin.user.wire),
              stateConfidence: const Value(null),
              updatedAt: Value(timestamp),
            ),
          );
        }
      }
    });
    return getThought(id, includeDeleted: true);
  }

  /// Parks a thought until [parkedUntil] without deleting or reviewing it.
  Future<Thought> parkThought(
    String id, {
    required DateTime parkedUntil,
    DateTime? now,
  }) async {
    final timestamp = ensureUtc(now ?? clock.now());
    await _updateParkLifecycle(
      id,
      ThoughtsCompanion(
        parkStatus: Value(ParkStatus.parked.wire),
        parkedUntil: Value(ensureUtc(parkedUntil)),
        updatedAt: Value(timestamp),
      ),
    );
    return getThought(id, includeDeleted: true);
  }

  /// Marks a parked/faded thought as archived. Clears any park deadline.
  Future<Thought> markArchivedFaded(String id, {DateTime? now}) async {
    final timestamp = ensureUtc(now ?? clock.now());
    await _updateParkLifecycle(
      id,
      ThoughtsCompanion(
        parkStatus: Value(ParkStatus.archivedFaded.wire),
        parkedUntil: const Value(null),
        updatedAt: Value(timestamp),
      ),
    );
    return getThought(id, includeDeleted: true);
  }

  /// Promotes a thought back into active review: `promoted` and
  /// `review_status` resets to `unreviewed` so it can be reviewed again.
  Future<Thought> promoteThought(String id, {DateTime? now}) async {
    final timestamp = ensureUtc(now ?? clock.now());
    await _updateParkLifecycle(
      id,
      ThoughtsCompanion(
        parkStatus: Value(ParkStatus.promoted.wire),
        parkedUntil: const Value(null),
        reviewStatus: const Value('unreviewed'),
        updatedAt: Value(timestamp),
      ),
    );
    return getThought(id, includeDeleted: true);
  }

  Future<void> _updateParkLifecycle(
    String id,
    ThoughtsCompanion companion,
  ) async {
    final row = await _thoughts.findThought(id);
    if (row == null) throw ThoughtNotFound(id);
    await _thoughts.updateThought(id, companion);
  }

  /// Saves (upserts) a 7-day loop snooze for [clusterKey]. Defaults to
  /// 7 days from [now] (or the clock) when [snoozedUntil] is omitted.
  Future<LoopSnooze> saveLoopSnooze({
    required String clusterKey,
    DateTime? snoozedUntil,
    DateTime? now,
  }) async {
    final key = clusterKey.trim();
    if (key.isEmpty) {
      throw ArgumentError.value(clusterKey, 'clusterKey', 'must not be empty');
    }
    final timestamp = ensureUtc(now ?? clock.now());
    final until = ensureUtc(
      snoozedUntil ?? timestamp.add(const Duration(days: 7)),
    );
    await db
        .into(db.loopSnoozes)
        .insertOnConflictUpdate(
          LoopSnoozesCompanion.insert(
            clusterKey: key,
            snoozedUntil: until,
            updatedAt: timestamp,
          ),
        );
    return LoopSnooze(
      clusterKey: key,
      snoozedUntil: until,
      updatedAt: timestamp,
    );
  }

  Future<LoopSnooze?> getLoopSnooze(String clusterKey) async {
    final row = await (db.select(
      db.loopSnoozes,
    )..where((s) => s.clusterKey.equals(clusterKey))).getSingleOrNull();
    return row == null ? null : loopSnoozeFromRow(row);
  }

  /// All snoozes ordered by deadline, optionally only those still active
  /// at [now] (or the clock).
  Future<List<LoopSnooze>> listLoopSnoozes({
    bool activeOnly = false,
    DateTime? now,
  }) async {
    final query = db.select(db.loopSnoozes)
      ..orderBy([(s) => OrderingTerm.asc(s.snoozedUntil)]);
    if (activeOnly) {
      query.where(
        (s) => s.snoozedUntil.isBiggerThanValue(ensureUtc(now ?? clock.now())),
      );
    }
    final rows = await query.get();
    return [for (final row in rows) loopSnoozeFromRow(row)];
  }

  Future<void> clearLoopSnooze(String clusterKey) async {
    await (db.delete(
      db.loopSnoozes,
    )..where((s) => s.clusterKey.equals(clusterKey))).go();
  }

  /// Persists an already-decided Steadies edge from an anchor to the thought
  /// it grounds. Used by the quiet inspector's Ground This micro-prompt.
  Future<void> saveAcceptedSteadiesEdge({
    required String fromThoughtId,
    required String toThoughtId,
    required DateTime now,
    String reason = 'Grounded with a concrete anchor.',
  }) async {
    final timestamp = ensureUtc(now);
    await _edges.insertEdge(
      EdgesCompanion.insert(
        id: newUuid(),
        fromThoughtId: fromThoughtId,
        toThoughtId: toThoughtId,
        kind: EdgeKind.steadies.wire,
        status: EdgeStatus.accepted.wire,
        confidence: 1.0,
        reason: reason,
        method: 'ground_this',
        inferenceVersion: 'v0-rules-1',
        evidenceJson: '{}',
        createdAt: timestamp,
        updatedAt: timestamp,
        decidedAt: Value(timestamp),
      ),
    );
  }

  /// Records a 7-day lookback check-in for a cluster or thought.
  Future<LookbackCheckIn> saveLookbackCheckIn({
    required String targetId,
    required LookbackOutcome outcome,
    DateTime? checkedAt,
  }) async {
    final timestamp = ensureUtc(checkedAt ?? clock.now());
    final checkIn = LookbackCheckIn(
      id: newUuid(),
      targetId: targetId,
      outcome: outcome,
      checkedAt: timestamp,
    );
    await db
        .into(db.lookbackCheckIns)
        .insert(
          LookbackCheckInsCompanion.insert(
            id: checkIn.id,
            targetId: targetId,
            outcome: outcome.wire,
            checkedAt: timestamp,
          ),
        );
    return checkIn;
  }

  /// Check-ins for [targetId] (all targets when omitted), oldest first.
  Future<List<LookbackCheckIn>> getLookbackCheckIns({String? targetId}) async {
    final query = db.select(db.lookbackCheckIns)
      ..orderBy([
        (c) => OrderingTerm.asc(c.checkedAt),
        (c) => OrderingTerm.asc(c.id),
      ]);
    if (targetId != null) {
      query.where((c) => c.targetId.equals(targetId));
    }
    final rows = await query.get();
    return [for (final row in rows) lookbackCheckInFromRow(row)];
  }

  Future<LookbackCheckIn?> latestLookbackCheckIn(String targetId) async {
    final checkIns = await getLookbackCheckIns(targetId: targetId);
    if (checkIns.isEmpty) return null;
    return checkIns.last;
  }

  Future<void> softDeleteThought(String id, {DateTime? now}) async {
    final timestamp = ensureUtc(now ?? clock.now());
    await db.transaction(() async {
      final row = await _thoughts.findThought(id);
      if (row == null) throw ThoughtNotFound(id);
      await _thoughts.updateThought(
        id,
        ThoughtsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(timestamp),
        ),
      );
    });
  }

  /// Raw metadata update used by import merge (newest updated_at wins).
  Future<void> applyRawMetadata({
    required String id,
    required bool isDeleted,
    required DateTime updatedAt,
    int? temperature,
    bool updateTemperature = false,
  }) async {
    final companion = ThoughtsCompanion(
      isDeleted: Value(isDeleted),
      updatedAt: Value(ensureUtc(updatedAt)),
      temperature: updateTemperature
          ? Value(temperature)
          : const Value.absent(),
    );
    await _thoughts.updateThought(id, companion);
  }

  /// Applies schema v3 review and park metadata during import (newest
  /// `updated_at` wins at the call site).
  Future<void> applyImportedV3Metadata({
    required String id,
    required ReviewStatus reviewStatus,
    required DateTime? reviewedAt,
    required RawEmotion? userEmotion,
    required ThoughtState? userState,
    required ParkStatus parkStatus,
    required DateTime? parkedUntil,
  }) async {
    await _thoughts.updateThought(
      id,
      ThoughtsCompanion(
        reviewStatus: Value(reviewStatus.wire),
        reviewedAt: Value(reviewedAt == null ? null : ensureUtc(reviewedAt)),
        userEmotion: Value(userEmotion?.wire),
        userState: Value(userState?.wire),
        parkStatus: Value(parkStatus.wire),
        parkedUntil: Value(parkedUntil == null ? null : ensureUtc(parkedUntil)),
      ),
    );
  }

  /// Imports a lookback check-in with its stable bundle id (idempotent).
  /// Returns true when the row was inserted or updated.
  Future<bool> importLookbackCheckIn(LookbackCheckIn checkIn) async {
    final existing = await (db.select(
      db.lookbackCheckIns,
    )..where((c) => c.id.equals(checkIn.id))).getSingleOrNull();
    if (existing != null) {
      final existingCheckedAt = existing.checkedAt.toUtc();
      if (!ensureUtc(checkIn.checkedAt).isAfter(existingCheckedAt)) {
        return false;
      }
    }
    await db
        .into(db.lookbackCheckIns)
        .insertOnConflictUpdate(
          LookbackCheckInsCompanion.insert(
            id: checkIn.id,
            targetId: checkIn.targetId,
            outcome: checkIn.outcome.wire,
            checkedAt: ensureUtc(checkIn.checkedAt),
          ),
        );
    return true;
  }

  /// Imports a manual cluster label when it is newer than the local row.
  Future<bool> importClusterLabel({
    required String clusterId,
    required String label,
    required DateTime updatedAt,
  }) async {
    final key = clusterId.trim();
    final clean = label.trim();
    if (key.isEmpty || clean.isEmpty) return false;
    final existing = await (db.select(
      db.clusterLabels,
    )..where((c) => c.clusterId.equals(key))).getSingleOrNull();
    final incoming = ensureUtc(updatedAt);
    if (existing != null && !incoming.isAfter(existing.updatedAt.toUtc())) {
      return false;
    }
    await db
        .into(db.clusterLabels)
        .insertOnConflictUpdate(
          ClusterLabelsCompanion.insert(
            clusterId: key,
            label: clean,
            updatedAt: incoming,
          ),
        );
    return true;
  }

  Future<bool> upsertPulseIfNewer({
    required String thoughtId,
    required DateTime pulseAt,
    required String emotion,
    required double intensityBoost,
  }) async {
    final existing = await _thoughts.findPulse(thoughtId);
    final incoming = ensureUtc(pulseAt);
    if (existing != null && !incoming.isAfter(existing.pulseAt.toUtc())) {
      return false;
    }
    await _thoughts.insertPulse(
      VentPulsesCompanion.insert(
        thoughtId: thoughtId,
        pulseAt: incoming,
        emotion: emotion,
        intensityBoost: intensityBoost,
      ),
    );
    return true;
  }

  Future<void> replaceEmbeddingsForModel({
    required String modelName,
    required String embeddingVersion,
    required List<ThoughtEmbeddingsCompanion> rows,
  }) => _derived.replaceEmbeddingsForModel(
    modelName: modelName,
    embeddingVersion: embeddingVersion,
    rows: rows,
  );

  Future<void> upsertEmbeddings(List<ThoughtEmbeddingsCompanion> rows) =>
      _derived.upsertEmbeddings(rows);

  Future<void> deleteOtherEmbeddings({
    required String modelName,
    required String embeddingVersion,
  }) => _derived.deleteOtherEmbeddings(
    modelName: modelName,
    embeddingVersion: embeddingVersion,
  );

  Future<void> deleteEmbeddingsForThoughtIds(Iterable<String> thoughtIds) =>
      _derived.deleteEmbeddingsForThoughtIds(thoughtIds);

  Future<List<ThoughtEmbeddingRow>> listEmbeddings({
    String? modelName,
    String? embeddingVersion,
  }) => _derived.listEmbeddings(
    modelName: modelName,
    embeddingVersion: embeddingVersion,
  );

  Future<Map<String, List<double>>> embeddingVectors({
    String? modelName,
    String? embeddingVersion,
  }) async {
    final rows = await _derived.listEmbeddings(
      modelName: modelName,
      embeddingVersion: embeddingVersion,
    );
    return {
      for (final row in rows) row.thoughtId: decodeEmbeddingVector(row.vector),
    };
  }

  Future<String?> getSetting(String key) => _derived.getSetting(key);

  Future<void> setSetting(String key, String value) =>
      _derived.setSetting(key, value);

  Future<Map<String, String>> clusterLabelOverrides() async {
    final rows = await db.select(db.clusterLabels).get();
    return {for (final row in rows) row.clusterId: row.label};
  }

  Future<void> setClusterLabel(
    String clusterId,
    String label, {
    DateTime? now,
  }) async {
    final clean = label.trim();
    if (clean.isEmpty) {
      await clearClusterLabel(clusterId);
      return;
    }
    await db
        .into(db.clusterLabels)
        .insertOnConflictUpdate(
          ClusterLabelsCompanion.insert(
            clusterId: clusterId,
            label: clean,
            updatedAt: ensureUtc(now ?? clock.now()),
          ),
        );
  }

  Future<void> clearClusterLabel(String clusterId) async {
    await (db.delete(
      db.clusterLabels,
    )..where((c) => c.clusterId.equals(clusterId))).go();
  }
}
