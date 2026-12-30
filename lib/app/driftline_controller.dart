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
import '../domain/thought.dart';
import '../domain/vent.dart';
import '../features/nudges/nudge_policy.dart';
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

  bool get initialized => _initialized;

  /// Loads saved preferences, optionally seeds the synthetic fixture into an
  /// empty vault, and computes the first lens projections.
  Future<void> initialize({bool autoSeed = true}) async {
    if (_initialized) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final stored = await thoughts.getSetting(nudgesOptInSettingKey);
      nudgesOptIn = stored == 'true';
      nudgePolicy.setOptIn(nudgesOptIn);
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
  }

  /// Captures a new thought (regular or vented) and refreshes lenses.
  Future<Thought> captureThought({
    required String content,
    int? temperature,
    VentMode ventMode = VentMode.none,
    String? emotion,
  }) async {
    final recorded = await inference.captureThought(
      content: content,
      temperature: temperature,
      ventMode: ventMode,
      emotion: emotion,
      now: clock.now(),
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
    await thoughts.saveBlindReview(
      thoughtId,
      emotion: emotion,
      state: state,
      now: clock.now(),
    );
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
    return codec.encode(
      thoughts: exportedThoughts,
      edges: exportedEdges,
      exportedAt: clock.now(),
      inferenceVersion: inference.inferenceVersion,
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
