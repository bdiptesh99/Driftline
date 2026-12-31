import '../data/db/app_database.dart';
import '../data/repositories/edge_repository.dart';
import '../data/repositories/thought_repository.dart';
import '../domain/edge.dart';
import '../domain/emotion.dart';
import '../domain/thought.dart';
import '../domain/vent.dart';
import '../inference/state_classifier.dart';
import '../lenses/temperature_lens.dart';
import 'jsonl_codec.dart';

class MergeReport {
  int insertedThoughts = 0;
  int skippedDuplicateThoughts = 0;
  int conflicts = 0;
  int importedPulses = 0;
  int importedUserStates = 0;
  int importedUserEmotions = 0;
  int insertedEdges = 0;
  int updatedEdges = 0;
  int skippedEdges = 0;
  int importedLoopSnoozes = 0;
  int importedLookbackCheckIns = 0;
  int importedClusterLabels = 0;
  final List<String> warnings = [];
  final List<String> conflictDetails = [];
  final Map<String, String> aliases = {};

  int get changedCount =>
      insertedThoughts +
      importedPulses +
      importedUserStates +
      importedUserEmotions +
      insertedEdges +
      updatedEdges +
      importedLoopSnoozes +
      importedLookbackCheckIns +
      importedClusterLabels;

  Map<String, Object?> toJson() => {
    'insertedthoughts': insertedThoughts,
    'skipped_duplicatethoughts': skippedDuplicateThoughts,
    'conflicts': conflicts,
    'imported_pulses': importedPulses,
    'imported_user_states': importedUserStates,
    'imported_user_emotions': importedUserEmotions,
    'insertededges': insertedEdges,
    'updatededges': updatedEdges,
    'skippededges': skippedEdges,
    'imported_loop_snoozes': importedLoopSnoozes,
    'imported_lookback_checkins': importedLookbackCheckIns,
    'imported_cluster_labels': importedClusterLabels,
    'warnings': warnings,
    'conflicts_detail': conflictDetails,
    'aliases': aliases,
  };
}

/// Merges a decoded JSONL bundle by UUID + content_hash.
///
/// Accepted/rejected edge decisions are sticky. Tombstones follow newest
/// `updated_at`. Raw local content is never overwritten on conflict.
class BundleMerger {
  BundleMerger({required this.thoughts, required this.edges, required this.db});

  final ThoughtRepository thoughts;
  final EdgeRepository edges;
  final AppDatabase db;

  Future<MergeReport> merge(DecodedBundle bundle, {DateTime? now}) async {
    final report = MergeReport()..warnings.addAll(bundle.warnings);
    await db.transaction(() async {
      final localThoughts = await thoughts.listThoughts(includeDeleted: true);
      final localUpdatedBefore = <String, DateTime>{
        for (final thought in localThoughts) thought.id: thought.updatedAt,
      };
      final localById = <String, Thought>{
        for (final thought in localThoughts) thought.id: thought,
      };
      final activeHashToId = <String, String>{
        for (final thought in localThoughts)
          if (!thought.isDeleted &&
              thought.ventMode == VentMode.none &&
              thought.contentHash != null)
            thought.contentHash!: thought.id,
      };

      final latestPulse = <String, BundlePulse>{};
      for (final pulse in bundle.pulses) {
        final current = latestPulse[pulse.thoughtId];
        if (current == null || pulse.pulseAt.isAfter(current.pulseAt)) {
          latestPulse[pulse.thoughtId] = pulse;
        }
      }
      final latestState = <String, BundleStateOverride>{};
      for (final state in bundle.userStates) {
        final current = latestState[state.thoughtId];
        if (current == null || state.updatedAt.isAfter(current.updatedAt)) {
          latestState[state.thoughtId] = state;
        }
      }
      final latestEmotion = <String, BundleEmotionOverride>{};
      for (final override in bundle.userEmotions) {
        final current = latestEmotion[override.thoughtId];
        if (current == null || override.updatedAt.isAfter(current.updatedAt)) {
          latestEmotion[override.thoughtId] = override;
        }
      }

      // 1. Thoughts: match by id, dedupe by content_hash, keep local on
      // conflict, apply newest tombstone/metadata only.
      for (final incoming in bundle.thoughts) {
        final existing = localById[incoming.id];
        if (existing != null) {
          final samePlainText =
              existing.ventMode == VentMode.none &&
              incoming.ventMode == VentMode.none &&
              existing.contentHash != null &&
              existing.contentHash == incoming.contentHash;
          final sameVent =
              existing.ventMode != VentMode.none &&
              existing.ventMode == incoming.ventMode &&
              existing.contentHash == null &&
              incoming.contentHash == null;
          if (!samePlainText && !sameVent) {
            report.conflicts++;
            report.conflictDetails.add(
              'Kept local thought ${incoming.id}: incoming content differs.',
            );
            continue;
          }
          if (incoming.updatedAt.isAfter(existing.updatedAt)) {
            await thoughts.applyRawMetadata(
              id: incoming.id,
              isDeleted: incoming.isDeleted,
              updatedAt: incoming.updatedAt,
              temperature: incoming.temperature,
              updateTemperature: true,
            );
            final refreshed = await thoughts.findThought(
              incoming.id,
              includeDeleted: true,
            );
            if (refreshed != null) {
              localById[incoming.id] = refreshed;
              if (incoming.carriesReviewMetadata ||
                  incoming.carriesParkMetadata) {
                await thoughts.applyImportedV3Metadata(
                  id: incoming.id,
                  reviewStatus: incoming.carriesReviewMetadata
                      ? incoming.reviewStatus
                      : refreshed.reviewStatus,
                  reviewedAt: incoming.carriesReviewMetadata
                      ? incoming.reviewedAt
                      : refreshed.reviewedAt,
                  userEmotion: incoming.carriesReviewMetadata
                      ? incoming.userEmotion
                      : refreshed.userEmotion,
                  userState: incoming.carriesReviewMetadata
                      ? incoming.userState
                      : refreshed.userState,
                  parkStatus: incoming.carriesParkMetadata
                      ? incoming.parkStatus
                      : refreshed.parkStatus,
                  parkedUntil: incoming.carriesParkMetadata
                      ? incoming.parkedUntil
                      : refreshed.parkedUntil,
                );
                final afterMeta = await thoughts.findThought(
                  incoming.id,
                  includeDeleted: true,
                );
                if (afterMeta != null) localById[incoming.id] = afterMeta;
              }
            }
          }
          continue;
        }

        if (incoming.ventMode == VentMode.none) {
          final duplicateId = activeHashToId[incoming.contentHash];
          if (duplicateId != null) {
            report.skippedDuplicateThoughts++;
            report.aliases[incoming.id] = duplicateId;
            continue;
          }
          final classification = classifyState(incoming.content!);
          final inserted = await thoughts.insertRawThought(
            id: incoming.id,
            content: incoming.content!,
            state: classification.state,
            stateOrigin: StateOrigin.inferred,
            stateConfidence: classification.confidence,
            inferredTemperature: estimateTemperatureFrom(
              state: classification.state,
              content: incoming.content,
            ),
            inferenceVersion: bundle.header.inferenceVersion,
            createdAt: incoming.createdAt,
            updatedAt: incoming.updatedAt,
            temperature: incoming.temperature,
            emotion: incoming.emotion,
            emotionOrigin: incoming.emotionOrigin,
            emotionConfidence: incoming.emotionConfidence,
            source: ThoughtSource.import,
            isDeleted: incoming.isDeleted,
          );
          if (incoming.carriesReviewMetadata || incoming.carriesParkMetadata) {
            await thoughts.applyImportedV3Metadata(
              id: inserted.id,
              reviewStatus: incoming.reviewStatus,
              reviewedAt: incoming.reviewedAt,
              userEmotion: incoming.userEmotion,
              userState: incoming.userState,
              parkStatus: incoming.parkStatus,
              parkedUntil: incoming.parkedUntil,
            );
            localById[incoming.id] =
                await thoughts.findThought(incoming.id, includeDeleted: true) ??
                inserted;
          } else {
            localById[incoming.id] = inserted;
          }
          if (!incoming.isDeleted) {
            activeHashToId[incoming.contentHash!] = incoming.id;
          }
          report.insertedThoughts++;
        } else {
          final inserted = await thoughts.insertImportedVentStub(
            id: incoming.id,
            ventMode: incoming.ventMode,
            pulse: null,
            emotion: incoming.emotion,
            emotionOrigin: incoming.emotionOrigin,
            emotionConfidence: incoming.emotionConfidence,
            state: ThoughtState.spark,
            stateOrigin: StateOrigin.inferred,
            stateConfidence: 0.35,
            inferredTemperature: estimateTemperatureFrom(
              state: ThoughtState.spark,
            ),
            inferenceVersion: bundle.header.inferenceVersion,
            createdAt: incoming.createdAt,
            updatedAt: incoming.updatedAt,
            isDeleted: incoming.isDeleted,
            temperature: incoming.temperature,
            source: ThoughtSource.import,
          );
          localById[incoming.id] = inserted;
          if (incoming.carriesReviewMetadata || incoming.carriesParkMetadata) {
            await thoughts.applyImportedV3Metadata(
              id: inserted.id,
              reviewStatus: incoming.reviewStatus,
              reviewedAt: incoming.reviewedAt,
              userEmotion: incoming.userEmotion,
              userState: incoming.userState,
              parkStatus: incoming.parkStatus,
              parkedUntil: incoming.parkedUntil,
            );
            localById[incoming.id] =
                await thoughts.findThought(incoming.id, includeDeleted: true) ??
                inserted;
          }
          report.insertedThoughts++;
        }
      }

      // 2. Vent pulses: merged by thought_id; newest pulse_at wins.
      for (final pulse in latestPulse.values) {
        final targetId = report.aliases[pulse.thoughtId] ?? pulse.thoughtId;
        final target =
            localById[targetId] ??
            await thoughts.findThought(targetId, includeDeleted: true);
        if (target == null) {
          report.warnings.add(
            'Skipped pulse for unknown thought ${pulse.thoughtId}.',
          );
          continue;
        }
        if (target.ventMode == VentMode.none) {
          report.warnings.add(
            'Ignored vent pulse for non-vent thought ${pulse.thoughtId}.',
          );
          continue;
        }
        final applied = await thoughts.upsertPulseIfNewer(
          thoughtId: targetId,
          pulseAt: pulse.pulseAt,
          emotion: pulse.emotion,
          intensityBoost: pulse.intensityBoost,
        );
        if (applied) {
          report.importedPulses++;
          final refreshed = await thoughts.findThought(
            targetId,
            includeDeleted: true,
          );
          final pulseEmotion = RawEmotion.tryParse(pulse.emotion);
          if (refreshed != null &&
              !refreshed.isUserEmotion &&
              pulseEmotion != null &&
              refreshed.emotion != pulseEmotion) {
            await thoughts.updateInferredEmotion(
              targetId,
              pulseEmotion,
              refreshed.emotionConfidence ?? 0,
            );
          }
        }
      }

      // 3. User state overrides: newer user override wins; never import
      // inferred states (decode already filters those).
      for (final state in latestState.values) {
        final targetId = report.aliases[state.thoughtId] ?? state.thoughtId;
        final exists =
            localById.containsKey(targetId) ||
            await thoughts.findThought(targetId, includeDeleted: true) != null;
        if (!exists) {
          report.warnings.add(
            'Skipped state override for unknown thought ${state.thoughtId}.',
          );
          continue;
        }
        final applied = await thoughts.importUserStateOverride(
          thoughtId: targetId,
          state: state.state,
          updatedAt: state.updatedAt,
          inferenceVersion: state.inferenceVersion,
        );
        if (applied) report.importedUserStates++;
      }

      // 3b. User emotion overrides: newer user override wins; inferred
      // emotions are never imported from a bundle override line.
      for (final override in latestEmotion.values) {
        final targetId =
            report.aliases[override.thoughtId] ?? override.thoughtId;
        final exists =
            localById.containsKey(targetId) ||
            await thoughts.findThought(targetId, includeDeleted: true) != null;
        if (!exists) {
          report.warnings.add(
            'Skipped emotion override for unknown thought '
            '${override.thoughtId}.',
          );
          continue;
        }
        final applied = await thoughts.importUserEmotionOverride(
          thoughtId: targetId,
          emotion: override.emotion,
          updatedAt: override.updatedAt,
          existingUpdatedAt: localUpdatedBefore[targetId],
        );
        if (applied) report.importedUserEmotions++;
      }

      // 4. Edges: upsert by id or (from, to, kind) with sticky decisions.
      for (final incoming in bundle.edges) {
        final fromId =
            report.aliases[incoming.fromThoughtId] ?? incoming.fromThoughtId;
        final toId =
            report.aliases[incoming.toThoughtId] ?? incoming.toThoughtId;
        if (fromId == toId) {
          report.skippedEdges++;
          report.warnings.add(
            'Skipped edge ${incoming.id} because it now links a thought to '
            'itself.',
          );
          continue;
        }
        final fromExists =
            localById.containsKey(fromId) ||
            await thoughts.findThought(fromId, includeDeleted: true) != null;
        final toExists =
            localById.containsKey(toId) ||
            await thoughts.findThought(toId, includeDeleted: true) != null;
        if (!fromExists || !toExists) {
          report.skippedEdges++;
          report.warnings.add(
            'Skipped edge ${incoming.id}: endpoint thought is missing.',
          );
          continue;
        }
        final candidate = incoming.copyWith(
          fromThoughtId: fromId,
          toThoughtId: toId,
        );
        var local = await edges.findEdge(incoming.id);
        if (local != null &&
            (local.fromThoughtId != fromId ||
                local.toThoughtId != toId ||
                local.kind != incoming.kind)) {
          final bySignature = await edges.findEdgeBySignature(
            fromThoughtId: fromId,
            toThoughtId: toId,
            kind: incoming.kind,
          );
          if (bySignature != null && bySignature.id != local.id) {
            report.skippedEdges++;
            report.warnings.add(
              'Skipped edge ${incoming.id}: id and signature point to '
              'different local edges.',
            );
            continue;
          }
        } else {
          local ??= await edges.findEdgeBySignature(
            fromThoughtId: fromId,
            toThoughtId: toId,
            kind: incoming.kind,
          );
        }

        if (local == null) {
          await edges.insertEdgeRecord(candidate);
          report.insertedEdges++;
          continue;
        }
        final merged = _mergeEdge(local, candidate);
        if (merged != null) {
          await edges.overwriteEdge(merged);
          report.updatedEdges++;
        }
      }

      // 5. Schema v3 toolkit state: loop snoozes, lookback check-ins, and
      // manual cluster labels. Each merge is newest-wins and idempotent.
      for (final snooze in bundle.loopSnoozes) {
        final existing = await thoughts.getLoopSnooze(snooze.clusterKey);
        if (existing != null && !snooze.updatedAt.isAfter(existing.updatedAt)) {
          continue;
        }
        await thoughts.saveLoopSnooze(
          clusterKey: snooze.clusterKey,
          snoozedUntil: snooze.snoozedUntil,
          now: snooze.updatedAt,
        );
        report.importedLoopSnoozes++;
      }

      for (final incoming in bundle.lookbackCheckIns) {
        final targetId = report.aliases[incoming.targetId] ?? incoming.targetId;
        final applied = await thoughts.importLookbackCheckIn(
          LookbackCheckIn(
            id: incoming.id,
            targetId: targetId,
            outcome: incoming.outcome,
            checkedAt: incoming.checkedAt,
          ),
        );
        if (applied) report.importedLookbackCheckIns++;
      }

      for (final label in bundle.clusterLabels) {
        final applied = await thoughts.importClusterLabel(
          clusterId: label.clusterId,
          label: label.label,
          updatedAt: label.updatedAt,
        );
        if (applied) report.importedClusterLabels++;
      }
    });
    return report;
  }

  Edge? _mergeEdge(Edge local, Edge incoming) {
    final localDecided = local.status != EdgeStatus.suggested;
    final incomingDecided = incoming.status != EdgeStatus.suggested;

    if (!localDecided) {
      if (!incomingDecided) {
        if (!incoming.updatedAt.isAfter(local.updatedAt)) return null;
        return _applyIncoming(local, incoming);
      }
      // Local is still suggested: importing a decision adopts it.
      return _applyIncoming(local, incoming);
    }

    // Local decision is sticky: suggested updates never regress it.
    if (!incomingDecided) return null;

    if (local.status != incoming.status) {
      final localAt = local.decidedAt;
      final incomingAt = incoming.decidedAt;
      final incomingWins =
          incomingAt != null &&
          (localAt == null || incomingAt.isAfter(localAt));
      if (!incomingWins) return null;
      return _applyIncoming(local, incoming);
    }

    if (!incoming.updatedAt.isAfter(local.updatedAt)) return null;
    return _applyIncoming(local, incoming, keepNewerDecidedAt: true);
  }

  Edge _applyIncoming(
    Edge local,
    Edge incoming, {
    bool keepNewerDecidedAt = false,
  }) {
    var decidedAt = incoming.decidedAt;
    if (keepNewerDecidedAt &&
        local.decidedAt != null &&
        (decidedAt == null || local.decidedAt!.isAfter(decidedAt))) {
      decidedAt = local.decidedAt;
    }
    return incoming.copyWith(
      id: local.id,
      createdAt: local.createdAt,
      decidedAt: decidedAt,
    );
  }
}
