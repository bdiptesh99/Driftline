import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../data/db/app_database.dart';
import '../data/repositories/edge_repository.dart';
import '../data/repositories/fixture_loader.dart';
import '../data/repositories/lens_repository.dart';
import '../data/repositories/thought_repository.dart';
import '../domain/edge.dart';
import '../domain/emotion.dart';
import '../domain/lens_models.dart';
import '../domain/park_schedule.dart';
import '../domain/thought.dart';
import '../domain/vent.dart';
import '../features/nudges/nudge_policy.dart';
import '../inference/clustering.dart';
import '../inference/embeddings_adapter.dart';
import '../inference/inference_service.dart';
import '../inference/onnx_embeddings_adapter.dart';
import '../lenses/gravity_lens.dart';
import '../lenses/headspace_lens.dart';
import '../lenses/temperature_lens.dart';
import '../lenses/trajectory_lens.dart';
import '../sync/bundle_merger.dart';
import '../sync/jsonl_codec.dart';

const String nudgesOptInSettingKey = 'nudges_opt_in';
const String dailyUnpackWindowSettingKey = 'daily_unpack_window';
const String loopDecisionLinksSettingKey = 'loop_decision_links';
const int maxQuietCardsPerSession = 1;

/// Curated concrete what/how prompts for the inspector's Ground This flow.
const List<String> groundingQuestions = [
  'What exact moment triggered this?',
  "What's one small thing within your control today?",
  "What actually happened vs. what's the story?",
  'What would make the next hour feel 10% lighter?',
  'What do you need to hear from someone you trust?',
];

const int lookbackEligibilityDays = 7;
const int minLookbackClusterThoughts = 2;
const int lookbackClusterWindowDays = 30;

/// A heavy past Tension cluster or thought eligible for one quiet lookback.
class LookbackCandidate {
  const LookbackCandidate({
    required this.targetId,
    required this.label,
    required this.isCluster,
    required this.thoughtIds,
    required this.firstSeenAt,
  });

  final String targetId;
  final String label;
  final bool isCluster;
  final List<String> thoughtIds;
  final DateTime firstSeenAt;

  String get prompt => 'Last week $label felt heavy. How does it look now?';
}

/// Finds old Tension clusters/thoughts that have no saved lookback check-in.
/// Uses the same active 30-day clustering window as Trajectory so cluster IDs
/// line up with the timeline markers.
List<LookbackCandidate> detectLookbackCandidates(
  List<Thought> thoughts, {
  required DateTime now,
  int eligibilityDays = lookbackEligibilityDays,
  int clusterWindowDays = lookbackClusterWindowDays,
  int minClusterThoughts = minLookbackClusterThoughts,
  Map<String, List<double>>? embeddings,
  Map<String, String>? labelOverrides,
  Set<String> checkedTargetIds = const {},
}) {
  final end = now.toUtc();
  final cutoff = end.subtract(Duration(days: eligibilityDays));
  final start = end.subtract(Duration(days: clusterWindowDays));
  final active = thoughts
      .where(
        (thought) =>
            !thought.isDeleted &&
            !thought.isParkedOrFaded &&
            !thought.createdAt.isBefore(start) &&
            !thought.createdAt.isAfter(end),
      )
      .toList();
  if (active.isEmpty) return const [];

  bool isOldTension(Thought thought) {
    if (thought.isDeleted || thought.isParkedOrFaded || thought.isVent) {
      return false;
    }
    final effectiveState = thought.userState ?? thought.state;
    return effectiveState == ThoughtState.tension &&
        !thought.createdAt.isAfter(cutoff);
  }

  final clustering = clusterThoughts(
    active,
    now: end,
    windowDays: clusterWindowDays,
    embeddings: embeddings,
    labelOverrides: labelOverrides,
  );
  final byId = {for (final thought in active) thought.id: thought};
  final handledOldIds = <String>{};
  final candidates = <LookbackCandidate>[];
  for (final cluster in clustering.clusters) {
    final oldMembers = [
      for (final thoughtId in cluster.thoughtIds)
        if (byId[thoughtId] != null && isOldTension(byId[thoughtId]!))
          byId[thoughtId]!,
    ];
    if (oldMembers.length < minClusterThoughts) continue;
    handledOldIds.addAll(oldMembers.map((thought) => thought.id));
    final checkedCluster =
        checkedTargetIds.contains(cluster.id) ||
        oldMembers.any((thought) => checkedTargetIds.contains(thought.id));
    if (checkedCluster) continue;
    candidates.add(
      LookbackCandidate(
        targetId: cluster.id,
        label: cluster.label,
        isCluster: true,
        thoughtIds: [for (final thought in oldMembers) thought.id],
        firstSeenAt: oldMembers
            .map((thought) => thought.createdAt)
            .reduce((a, b) => a.isBefore(b) ? a : b),
      ),
    );
  }

  for (final thought in thoughts) {
    if (!isOldTension(thought)) continue;
    if (handledOldIds.contains(thought.id)) continue;
    if (checkedTargetIds.contains(thought.id)) continue;
    candidates.add(
      LookbackCandidate(
        targetId: thought.id,
        label: thought.preview,
        isCluster: false,
        thoughtIds: [thought.id],
        firstSeenAt: thought.createdAt,
      ),
    );
  }

  candidates.sort((a, b) {
    if (a.isCluster != b.isCluster) return a.isCluster ? -1 : 1;
    if (a.isCluster) {
      final byCount = b.thoughtIds.length.compareTo(a.thoughtIds.length);
      if (byCount != 0) return byCount;
    }
    final byAge = a.firstSeenAt.compareTo(b.firstSeenAt);
    if (byAge != 0) return byAge;
    return a.targetId.compareTo(b.targetId);
  });
  return candidates;
}

/// Reusable per-session budget for quiet cards. Later prompts share this slot.
class QuietCardSlot {
  QuietCardSlot({this.maxCards = maxQuietCardsPerSession});

  final int maxCards;
  int _claimed = 0;

  int get claimedCount => _claimed;
  bool get isAvailable => _claimed < maxCards;
  bool get isUsed => _claimed >= maxCards;

  bool claim() {
    if (_claimed >= maxCards) return false;
    _claimed++;
    return true;
  }

  void reset() {
    _claimed = 0;
  }
}

/// Owns repositories, local inference, lens projections and app preferences.
class DriftlineController extends ChangeNotifier {
  factory DriftlineController({
    required AppDatabase db,
    required Clock clock,
    Future<EmbeddingsAdapter> Function()? engineLoader,
  }) {
    final thoughts = ThoughtRepository(db, clock);
    final edges = EdgeRepository(db, clock);
    final inference = InferenceService(
      thoughts: thoughts,
      edges: edges,
      clock: clock,
      engineLoader: engineLoader ?? loadOnnxOrFallbackAdapter,
    );
    return DriftlineController._(
      db: db,
      clock: clock,
      thoughts: thoughts,
      edges: edges,
      lensRepository: LensRepository(thoughts: thoughts, edges: edges),
      inference: inference,
      fixtureLoader: FixtureLoader(
        inference: inference,
        thoughts: thoughts,
        edges: edges,
      ),
      nudgePolicy: NudgePolicy(),
      codec: const JsonlBundleCodec(),
      merger: BundleMerger(thoughts: thoughts, edges: edges, db: db),
    );
  }

  DriftlineController._({
    required this.db,
    required this.clock,
    required this.thoughts,
    required this.edges,
    required this.lensRepository,
    required this.inference,
    required this.fixtureLoader,
    required this.nudgePolicy,
    required this.codec,
    required this.merger,
  });

  final AppDatabase db;
  final Clock clock;
  final ThoughtRepository thoughts;
  final EdgeRepository edges;
  final LensRepository lensRepository;
  final InferenceService inference;
  final FixtureLoader fixtureLoader;
  final NudgePolicy nudgePolicy;
  final JsonlBundleCodec codec;
  final BundleMerger merger;

  static const int windowDays = 30;

  bool _initialized = false;
  bool loading = false;
  String? error;

  List<Thought> allThoughts = const [];
  List<Edge> allEdges = const [];

  GravityLens? gravity;
  TrajectoryLens? trajectory;
  TemperatureLens? temperature;
  HeadspaceLens? headspace;
  Map<String, String> clusterLabels = const {};

  bool nudgesOptIn = false;
  String? nudgeMessage;
  bool fixtureSeeded = false;
  final QuietCardSlot quietCardSlot = QuietCardSlot();
  LoopCandidate? loopCard;
  LookbackCandidate? lookbackCard;
  Set<String> snoozedLoopClusterIds = const {};
  Set<String> checkedLookbackTargetIds = const {};

  /// Local-time Daily Unpack Window, defaulting to 18:30.
  int unpackHour = defaultUnpackHour;
  int unpackMinute = defaultUnpackMinute;

  bool get initialized => _initialized;
  String get unpackWindowLabel => formatUnpackWindow(unpackHour, unpackMinute);

  /// Non-deleted parked thoughts waiting for unpack, soonest deadline first.
  List<Thought> get parkedThoughts {
    final parked = allThoughts
        .where((thought) => !thought.isDeleted && thought.isParked)
        .toList();
    parked.sort((a, b) {
      final aUntil = a.parkedUntil;
      final bUntil = b.parkedUntil;
      if (aUntil != null && bUntil != null) {
        final byUntil = aUntil.compareTo(bUntil);
        if (byUntil != 0) return byUntil;
      } else if (aUntil != null) {
        return -1;
      } else if (bUntil != null) {
        return 1;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return parked;
  }

  /// Parked thoughts whose unpack deadline has arrived.
  List<Thought> get dueParkedThoughts {
    final now = clock.now();
    return parkedThoughts
        .where(
          (thought) =>
              thought.parkedUntil != null && !thought.parkedUntil!.isAfter(now),
        )
        .toList();
  }

  /// Loads saved preferences and computes the first lens projections. The
  /// vault starts empty on first launch unless [autoSeed] is explicitly set.
  Future<void> initialize({bool autoSeed = false}) async {
    if (_initialized) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final stored = await thoughts.getSetting(nudgesOptInSettingKey);
      nudgesOptIn = stored == 'true';
      nudgePolicy.setOptIn(nudgesOptIn);
      final unpackStored = await thoughts.getSetting(
        dailyUnpackWindowSettingKey,
      );
      final unpackWindow = parseUnpackWindow(unpackStored);
      unpackHour = unpackWindow.hour;
      unpackMinute = unpackWindow.minute;
      await inference.initializeEngine();
      if (autoSeed) {
        final result = await fixtureLoader.seedIfEmptyFromAsset(
          now: clock.now(),
        );
        fixtureSeeded = result.seeded;
      }
      await inference.refreshStaleEmbeddings(now: clock.now());
      await _reload();
      _initialized = true;
    } catch (_) {
      error = 'Could not open the local vault yet. Your thoughts are safe.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await _reload();
    notifyListeners();
  }

  Future<void> _reload() async {
    final now = clock.now();
    allThoughts = await thoughts.listThoughts();
    allEdges = await edges.listEdges();
    clusterLabels = await thoughts.clusterLabelOverrides();
    final lookbackCheckIns = await thoughts.getLookbackCheckIns();
    checkedLookbackTargetIds = {
      for (final checkIn in lookbackCheckIns) checkIn.targetId,
    };
    final activeSnoozes = await thoughts.listLoopSnoozes(
      activeOnly: true,
      now: now,
    );
    snoozedLoopClusterIds = {
      for (final snooze in activeSnoozes) snooze.clusterKey,
    };
    final decisionLinks = _decodeLoopDecisionLinks(
      await thoughts.getSetting(loopDecisionLinksSettingKey),
    );
    final decisionIds = {
      for (final thought in allThoughts)
        if (!thought.isDeleted &&
            !thought.isParkedOrFaded &&
            thought.state == ThoughtState.decision)
          thought.id,
    };
    final linkedDecisionThoughtIds = <String>{...decisionIds};
    for (final edge in allEdges) {
      if (edge.isDeleted || edge.status != EdgeStatus.accepted) continue;
      if (decisionIds.contains(edge.fromThoughtId)) {
        linkedDecisionThoughtIds.add(edge.toThoughtId);
      }
      if (decisionIds.contains(edge.toThoughtId)) {
        linkedDecisionThoughtIds.add(edge.fromThoughtId);
      }
    }
    final resolvedLinkClusters = {
      for (final entry in decisionLinks.entries)
        if (decisionIds.contains(entry.value)) entry.key,
    };
    Map<String, List<double>>? embeddings;
    if (inference.usesDenseEmbeddings) {
      final loaded = await thoughts.embeddingVectors(
        modelName: inference.modelName,
        embeddingVersion: inference.embeddingVersion,
      );
      if (loaded.isNotEmpty) embeddings = loaded;
    }
    gravity = buildGravity(
      allThoughts,
      now: now,
      days: windowDays,
      embeddings: embeddings,
      clusterLabels: clusterLabels,
    );
    trajectory = buildTrajectory(
      allThoughts,
      allEdges,
      now: now,
      days: windowDays,
      embeddings: embeddings,
      clusterLabels: clusterLabels,
      lookbackCheckIns: lookbackCheckIns,
    );
    temperature = buildTemperature(
      allThoughts,
      allEdges,
      now: now,
      days: windowDays,
      embeddings: embeddings,
      clusterLabels: clusterLabels,
    );
    headspace = buildHeadspace(
      allThoughts,
      allEdges,
      now: now,
      days: windowDays,
      embeddings: embeddings,
      clusterLabels: clusterLabels,
    );
    final prompt = nudgePolicy.maybePrompt(
      thoughtCount: gravity!.totalThoughts,
      fogLoopCount: temperature!.fogLoops.length,
      anchorCount: temperature!.anchors.length,
    );
    if (prompt != null) nudgeMessage = prompt;
    _refreshLoopCard(
      now: now,
      embeddings: embeddings,
      suppressedClusterIds: {...snoozedLoopClusterIds, ...resolvedLinkClusters},
      linkedDecisionThoughtIds: linkedDecisionThoughtIds,
    );
    if (loopCard == null) {
      _refreshLookbackCard(now: now, embeddings: embeddings);
    }
  }

  Map<String, String> _decodeLoopDecisionLinks(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return {
          for (final entry in decoded.entries)
            if (entry.value is String) entry.key: entry.value as String,
        };
      }
    } catch (_) {
      // Ignore malformed local metadata and fall back to no links.
    }
    return {};
  }

  void _refreshLoopCard({
    required DateTime now,
    required Map<String, List<double>>? embeddings,
    required Set<String> suppressedClusterIds,
    required Set<String> linkedDecisionThoughtIds,
  }) {
    if (!nudgesOptIn) return;
    if (loopCard != null) return;
    if (!quietCardSlot.isAvailable) return;
    final candidates = detectLoopCandidates(
      allThoughts,
      now: now,
      embeddings: embeddings,
      labelOverrides: clusterLabels,
      snoozedClusterIds: suppressedClusterIds,
      linkedDecisionThoughtIds: linkedDecisionThoughtIds,
    );
    if (candidates.isEmpty) return;
    if (quietCardSlot.claim()) {
      loopCard = candidates.first;
    }
  }

  void _refreshLookbackCard({
    required DateTime now,
    required Map<String, List<double>>? embeddings,
  }) {
    if (!nudgesOptIn) return;
    if (loopCard != null || lookbackCard != null) return;
    if (!quietCardSlot.isAvailable) return;
    final candidates = detectLookbackCandidates(
      allThoughts,
      now: now,
      embeddings: embeddings,
      labelOverrides: clusterLabels,
      checkedTargetIds: checkedLookbackTargetIds,
    );
    if (candidates.isEmpty) return;
    if (quietCardSlot.claim()) {
      lookbackCard = candidates.first;
    }
  }

  /// Captures a new thought (regular or vented) and refreshes lenses. When
  /// [park] is true the thought is saved parked until the next local Daily
  /// Unpack Window.
  Future<Thought> captureThought({
    required String content,
    int? temperature,
    VentMode ventMode = VentMode.none,
    String? emotion,
    bool park = false,
  }) async {
    final now = clock.now();
    final parkedUntil = park
        ? nextUnpackOccurrence(now, hour: unpackHour, minute: unpackMinute)
        : null;
    final recorded = await inference.captureThought(
      content: content,
      temperature: temperature,
      ventMode: ventMode,
      emotion: emotion,
      now: now,
      parkedUntil: parkedUntil,
    );
    await refresh();
    return recorded;
  }

  Future<void> overrideState(String thoughtId, ThoughtState state) async {
    await thoughts.updateThoughtState(thoughtId, state);
    await refresh();
  }

  Future<void> overrideEmotion(String thoughtId, RawEmotion emotion) async {
    await thoughts.updateThoughtEmotion(thoughtId, emotion, now: clock.now());
    await refresh();
  }

  /// Saves a blind-until-reviewed categorization: the user's emotion/state
  /// choices become the final truth, then refreshes app state. The
  /// repository records the choice in `user_*`, marks the thought
  /// `reviewed`, and mirrors it into the legacy fields.
  Future<void> saveBlindReview(
    String thoughtId, {
    RawEmotion? emotion,
    ThoughtState? state,
  }) async {
    final now = clock.now();
    await thoughts.saveBlindReview(
      thoughtId,
      emotion: emotion,
      state: state,
      now: now,
    );
    // Reviewed states/emotions feed edge rules, so recompute suggestions
    // immediately. Accepted/rejected decisions stay sticky in the repository.
    await inference.runInference(now: now);
    await refresh();
  }

  Future<void> renameCluster(String clusterId, String label) async {
    await thoughts.setClusterLabel(clusterId, label, now: clock.now());
    await refresh();
  }

  Future<void> clearClusterLabel(String clusterId) async {
    await thoughts.clearClusterLabel(clusterId);
    await refresh();
  }

  Future<void> acceptEdge(String edgeId) async {
    await edges.decideEdge(edgeId, EdgeStatus.accepted, now: clock.now());
    await refresh();
  }

  Future<void> rejectEdge(String edgeId) async {
    await edges.decideEdge(edgeId, EdgeStatus.rejected, now: clock.now());
    await refresh();
  }

  Future<void> deleteThought(String thoughtId) async {
    await thoughts.softDeleteThought(thoughtId, now: clock.now());
    await refresh();
  }

  Future<void> setNudgesOptIn(bool value) async {
    nudgesOptIn = value;
    nudgePolicy.setOptIn(value);
    await thoughts.setSetting(nudgesOptInSettingKey, value ? 'true' : 'false');
    if (value) {
      await _reload();
    }
    notifyListeners();
  }

  Future<void> setDailyUnpackWindow({
    required int hour,
    required int minute,
  }) async {
    if (hour < 0 || hour > 23) {
      throw ArgumentError.value(hour, 'hour', 'must be 0..23');
    }
    if (minute < 0 || minute > 59) {
      throw ArgumentError.value(minute, 'minute', 'must be 0..59');
    }
    unpackHour = hour;
    unpackMinute = minute;
    await thoughts.setSetting(
      dailyUnpackWindowSettingKey,
      formatUnpackWindow(hour, minute),
    );
    notifyListeners();
  }

  /// Unpack choice "Lost its charge": archive faded, keeping provenance and
  /// staying hidden from active lenses.
  Future<void> markThoughtFaded(String thoughtId) async {
    await thoughts.markArchivedFaded(thoughtId, now: clock.now());
    await refresh();
  }

  /// Unpack choice "Still matters": promote back into active review and
  /// trigger embedding/clustering inference.
  Future<void> promoteParkedThought(String thoughtId) async {
    final now = clock.now();
    await thoughts.promoteThought(thoughtId, now: now);
    await inference.runInference(now: now);
    await refresh();
  }

  /// Loop card "Yes": persists a reviewed Decision thought linked to the
  /// cluster. Uses the one quiet-card slot for this session.
  Future<Thought> submitLoopNextStep({
    required String clusterId,
    required String nextStep,
  }) async {
    final clean = nextStep.trim();
    if (clean.isEmpty) {
      throw ArgumentError('Next step must not be empty.');
    }
    final now = clock.now();
    final recorded = await inference.captureThought(content: clean, now: now);
    final reviewed = await thoughts.saveBlindReview(
      recorded.id,
      state: ThoughtState.decision,
      now: now,
    );
    final links = _decodeLoopDecisionLinks(
      await thoughts.getSetting(loopDecisionLinksSettingKey),
    );
    links[clusterId] = reviewed.id;
    await thoughts.setSetting(loopDecisionLinksSettingKey, jsonEncode(links));
    loopCard = null;
    await refresh();
    return thoughts.getThought(reviewed.id);
  }

  /// Loop card "No": persists a 7-day snooze for the cluster and clears the
  /// card. The active snooze also suppresses detection until it expires.
  Future<void> setLoopDownForNow(String clusterId) async {
    final now = clock.now();
    await thoughts.saveLoopSnooze(clusterKey: clusterId, now: now);
    loopCard = null;
    await refresh();
  }

  /// Saves one lookback outcome to SQLite, clears the shared quiet-card slot,
  /// and refreshes Trajectory markers.
  Future<LookbackCheckIn> recordLookbackOutcome({
    required String targetId,
    required LookbackOutcome outcome,
  }) async {
    final checkIn = await thoughts.saveLookbackCheckIn(
      targetId: targetId,
      outcome: outcome,
      checkedAt: clock.now(),
    );
    lookbackCard = null;
    await refresh();
    return checkIn;
  }

  /// Inspector "Ground this": saves the concrete reply as a reviewed Anchor
  /// thought and connects it to the original Tension thought with an accepted
  /// Steadies edge.
  Future<Thought> groundThis({
    required String thoughtId,
    required String reply,
  }) async {
    final clean = reply.trim();
    if (clean.isEmpty) {
      throw ArgumentError('Grounding reply must not be empty.');
    }
    final original = await thoughts.getThought(thoughtId);
    final effectiveState = original.userState ?? original.state;
    if (original.reviewStatus != ReviewStatus.reviewed ||
        effectiveState != ThoughtState.tension) {
      throw StateError(
        'Ground This is only available for reviewed Tension thoughts.',
      );
    }
    final now = clock.now();
    final recorded = await inference.captureThought(content: clean, now: now);
    final anchor = await thoughts.saveBlindReview(
      recorded.id,
      state: ThoughtState.anchor,
      now: now,
    );
    await thoughts.saveAcceptedSteadiesEdge(
      fromThoughtId: anchor.id,
      toThoughtId: thoughtId,
      now: now,
    );
    await refresh();
    return thoughts.getThought(anchor.id);
  }

  /// Edges touching a thought, quiet-inspector order.
  List<Edge> edgesForThought(String thoughtId) {
    return allEdges
        .where(
          (edge) =>
              !edge.isDeleted &&
              (edge.fromThoughtId == thoughtId ||
                  edge.toThoughtId == thoughtId),
        )
        .toList()
      ..sort((a, b) {
        final byStatus = _edgeStatusOrder(a.status)
            .compareTo(_edgeStatusOrder(b.status));
        if (byStatus != 0) return byStatus;
        return b.confidence.compareTo(a.confidence);
      });
  }

  int _edgeStatusOrder(EdgeStatus status) {
    switch (status) {
      case EdgeStatus.suggested:
        return 0;
      case EdgeStatus.accepted:
        return 1;
      case EdgeStatus.rejected:
        return 2;
    }
  }

  Thought? thoughtById(String? id) {
    if (id == null) return null;
    for (final thought in allThoughts) {
      if (thought.id == id) return thought;
    }
    return null;
  }

  /// Exports raw thoughts, pulses, user state overrides and edges as JSONL.
  /// Derived rows and sealed text are never included.
  Future<String> exportBundle() async {
    final exportedThoughts = await thoughts.listThoughts(includeDeleted: true);
    final exportedEdges = await edges.listEdges(includeDeleted: true);
    final exportedSnoozes = await thoughts.listLoopSnoozes();
    final exportedCheckIns = await thoughts.getLookbackCheckIns();
    final exportedLabels = await thoughts.clusterLabelOverrides();
    return codec.encode(
      thoughts: exportedThoughts,
      edges: exportedEdges,
      exportedAt: clock.now(),
      inferenceVersion: inference.inferenceVersion,
      loopSnoozes: exportedSnoozes,
      lookbackCheckIns: exportedCheckIns,
      clusterLabels: exportedLabels,
    );
  }

  /// Decodes, merges and locally rebuilds derived data from a JSONL bundle.
  Future<MergeReport> importBundle(String raw) async {
    final bundle = codec.decode(raw);
    final report = await merger.merge(bundle, now: clock.now());
    await inference.runInference(now: clock.now());
    await refresh();
    return report;
  }
}
