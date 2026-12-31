import '../core/clock.dart';
import '../core/ids.dart';
import '../data/db/app_database.dart';
import '../data/repositories/edge_repository.dart';
import '../data/repositories/thought_repository.dart';
import '../domain/edge.dart';
import '../domain/emotion.dart';
import '../domain/thought.dart';
import '../domain/vent.dart';
import '../lenses/temperature_lens.dart';
import 'deterministic_embeddings.dart';
import 'edge_rules.dart';
import 'embeddings_adapter.dart';
import 'emotion_inference.dart';
import 'llm_classifier.dart';
import 'state_classifier.dart';

class InferenceRunResult {
  const InferenceRunResult({
    required this.thoughtCount,
    required this.suggestionCount,
    required this.inferenceVersion,
    required this.enricher,
  });

  final int thoughtCount;
  final int suggestionCount;
  final String inferenceVersion;
  final String enricher;
}

/// Orchestrates capture/record -> derived rows, embeddings, edge suggestions.
///
/// All inference is local. Any optional enricher returns suggestions only; it
/// cannot mutate raw thoughts or accepted edges.
class InferenceService {
  InferenceService({
    required this.thoughts,
    required this.edges,
    required this.clock,
    this.config = const InferenceConfig(),
    EmbeddingsAdapter? embeddings,
    this.engineLoader,
    InferenceEnricher? enricher,
    this.windowDays = 30,
  }) : _embeddings = embeddings ?? DeterministicEmbeddingsAdapter(),
       enricher = enricher ?? const NoOpEnricher() {
    _emotionInference = EmotionInference(embeddings: _embeddings);
  }

  final ThoughtRepository thoughts;
  final EdgeRepository edges;
  final Clock clock;
  final InferenceConfig config;
  final Future<EmbeddingsAdapter> Function()? engineLoader;
  final InferenceEnricher enricher;
  final int windowDays;

  EmbeddingsAdapter _embeddings;
  late EmotionInference _emotionInference;
  bool _engineInitialized = false;
  Future<void>? _embeddingRefresh;

  EmbeddingsAdapter get embeddings => _embeddings;
  EmotionInference get emotionInference => _emotionInference;

  String get inferenceVersion => config.inferenceVersion;
  String get engineLabel => _embeddings.engineLabel;
  String get modelName => _embeddings.modelName;
  String get embeddingVersion => _embeddings.embeddingVersion;
  bool get usesDenseEmbeddings => _embeddings.isDense;
  String? get fallbackReason => _embeddings.fallbackReason;

  /// Resolves the active embedding engine (ONNX native or deterministic
  /// fallback). Safe to call multiple times.
  Future<void> initializeEngine() async {
    if (_engineInitialized) return;
    _engineInitialized = true;
    final loader = engineLoader;
    if (loader == null) return;
    try {
      final adapter = await loader();
      _embeddings = adapter;
    } catch (_) {
      _embeddings = DeterministicEmbeddingsAdapter(
        fallbackReason: 'On-device embedding model is unavailable; using deterministic fallback.',
      );
    }
    _emotionInference = EmotionInference(embeddings: _embeddings);
  }

  /// Records a plain thought without running edges (fixture/import helper).
  Future<Thought> recordThought(
    String content, {
    int? temperature,
    String? emotion,
    required DateTime createdAt,
    ThoughtSource source = ThoughtSource.fixture,
  }) async {
    final clean = validateThoughtContent(content);
    validateTemperature(temperature);
    final classification = classifyState(clean);
    final override = _parseOverride(emotion, temperature);
    final inferred = override == null
        ? await _emotionInference.infer(clean)
        : null;
    final resolvedEmotion = override ?? inferred!.emotion;
    final origin = override != null
        ? EmotionOrigin.user
        : EmotionOrigin.inferred;
    return thoughts.insertRawThought(
      content: clean,
      state: classification.state,
      stateOrigin: StateOrigin.inferred,
      stateConfidence: classification.confidence,
      inferredTemperature: estimateTemperatureFrom(
        state: classification.state,
        content: clean,
      ),
      inferenceVersion: inferenceVersion,
      createdAt: createdAt,
      temperature: temperature,
      emotion: resolvedEmotion,
      emotionOrigin: origin,
      emotionConfidence: inferred?.confidence,
      source: source,
    );
  }

  RawEmotion? _parseOverride(String? emotion, int? temperature) {
    if (emotion != null) {
      final parsed = RawEmotion.tryParse(emotion);
      if (parsed == null) {
        throw ArgumentError.value(emotion, 'emotion', 'Unknown emotion');
      }
      return parsed;
    }
    if (temperature != null) return legacyTemperatureToEmotion(temperature);
    return null;
  }

  /// Capture entry point: validates input, stores raw/pulse data, infers
  /// emotion and recomputes local suggestions and embeddings.
  Future<Thought> captureThought({
    required String content,
    int? temperature,
    VentMode ventMode = VentMode.none,
    String? emotion,
    DateTime? now,
    DateTime? parkedUntil,
  }) async {
    final effectiveNow = ensureUtc(now ?? clock.now());
    final clean = validateThoughtContent(content);
    validateTemperature(temperature);
    final classification = classifyState(clean);
    final inferredTemperature = estimateTemperatureFrom(
      state: classification.state,
      content: clean,
    );
    final override = _parseOverride(emotion, temperature);
    final inferred = override == null
        ? await _emotionInference.infer(clean)
        : null;
    final resolvedEmotion = override ?? inferred!.emotion;
    final origin = override != null
        ? EmotionOrigin.user
        : EmotionOrigin.inferred;
    final confidence = inferred?.confidence;
    final parkedStatus = parkedUntil == null
        ? ParkStatus.none
        : ParkStatus.parked;
    final parkedAt = parkedUntil == null ? null : ensureUtc(parkedUntil);

    late final Thought recorded;
    switch (ventMode) {
      case VentMode.none:
        recorded = await thoughts.insertRawThought(
          content: clean,
          state: classification.state,
          stateOrigin: StateOrigin.inferred,
          stateConfidence: classification.confidence,
          inferredTemperature: inferredTemperature,
          inferenceVersion: inferenceVersion,
          createdAt: effectiveNow,
          temperature: temperature,
          emotion: resolvedEmotion,
          emotionOrigin: origin,
          emotionConfidence: confidence,
          source: ThoughtSource.capture,
          parkStatus: parkedStatus,
          parkedUntil: parkedAt,
        );
      case VentMode.vent:
        // Literal text stays in memory only to derive the pulse. Nothing from
        // `clean` is persisted or exported.
        final pulse = deriveVentPulse(clean, emotion: resolvedEmotion.wire);
        recorded = await thoughts.insertReleasedVent(
          pulse: pulse,
          emotion: resolvedEmotion,
          emotionOrigin: origin,
          emotionConfidence: confidence,
          state: classification.state,
          stateOrigin: StateOrigin.inferred,
          stateConfidence: classification.confidence,
          inferredTemperature: inferredTemperature,
          inferenceVersion: inferenceVersion,
          createdAt: effectiveNow,
          temperature: temperature,
          source: ThoughtSource.capture,
          parkStatus: parkedStatus,
          parkedUntil: parkedAt,
        );
    }

    await runInference(now: effectiveNow);
    return thoughts.getThought(recorded.id);
  }

  /// Runs edge suggestion inference over the 30-day window and refreshes
  /// embeddings. Accepted/rejected edges are never overwritten.
  Future<InferenceRunResult> runInference({DateTime? now}) async {
    final effectiveNow = ensureUtc(now ?? clock.now());
    final since = effectiveNow.subtract(Duration(days: windowDays));
    final windowThoughts = (await thoughts.listThoughts(
      since: since,
      until: effectiveNow,
    )).where((thought) => !thought.isParkedOrFaded).toList();
    var suggestions = generateEdgeSuggestions(windowThoughts, config: config);

    final extra = enricher.enrich(windowThoughts, suggestions);
    if (extra.isNotEmpty) {
      final merged = <String, EdgeSuggestion>{
        for (final item in suggestions)
          '${item.fromThoughtId}|${item.toThoughtId}|${item.kind.wire}': item,
      };
      for (final item in extra) {
        if (item.fromThoughtId == item.toThoughtId) continue;
        if (item.confidence < 0 || item.confidence > 1) continue;
        final key =
            '${item.fromThoughtId}|${item.toThoughtId}|${item.kind.wire}';
        final current = merged[key];
        if (current == null || item.confidence > current.confidence) {
          merged[key] = item;
        }
      }
      suggestions = merged.values.toList();
    }

    await edges.upsertSuggestions(suggestions, now: effectiveNow);
    await refreshStaleEmbeddings(now: effectiveNow);
    return InferenceRunResult(
      thoughtCount: windowThoughts.length,
      suggestionCount: suggestions.length,
      inferenceVersion: inferenceVersion,
      enricher: enricher.name,
    );
  }

  /// Single-flight stale/missing embedding migration.
  ///
  /// Stored embeddings from an older model/version (or missing rows for new
  /// thoughts) are re-embedded with the active engine and obsolete rows are
  /// removed. Raw thoughts and edge decisions are never touched.
  Future<void> refreshStaleEmbeddings({DateTime? now}) {
    final pending = _embeddingRefresh;
    if (pending != null) return pending;
    final future = _doRefreshStaleEmbeddings(ensureUtc(now ?? clock.now()))
        .whenComplete(() => _embeddingRefresh = null);
    _embeddingRefresh = future;
    return future;
  }

  Future<void> _doRefreshStaleEmbeddings(DateTime now) async {
    final activeThoughts = (await thoughts.listThoughts())
        .where((thought) => !thought.isParkedOrFaded)
        .toList();
    final documents = <String, String>{
      for (final thought in activeThoughts)
        if (thought.content != null) thought.id: thought.content!,
    };

    if (_embeddings is DeterministicEmbeddingsAdapter) {
      final adapter = _embeddings as DeterministicEmbeddingsAdapter;
      // TF-IDF vectors depend on corpus vocabulary, so recompute fully.
      final result = adapter.embedCorpusWithVocabulary(documents);
      final rows = <ThoughtEmbeddingsCompanion>[];
      for (final entry in result.vectors.entries) {
        rows.add(
          _embeddingCompanion(
            thoughtId: entry.key,
            values: entry.value,
            now: now,
          ),
        );
      }
      await thoughts.replaceEmbeddingsForModel(
        modelName: adapter.modelName,
        embeddingVersion: adapter.embeddingVersion,
        rows: rows,
      );
      return;
    }

    final stored = await thoughts.listEmbeddings(
      modelName: _embeddings.modelName,
      embeddingVersion: _embeddings.embeddingVersion,
    );
    final storedIds = {for (final row in stored) row.thoughtId};
    final staleRows = await thoughts.listEmbeddings();
    final hasObsolete = staleRows.any(
      (row) =>
          row.modelName != _embeddings.modelName ||
          row.embeddingVersion != _embeddings.embeddingVersion,
    );
    final orphanIds = storedIds.difference(documents.keys.toSet());
    final missingIds = documents.keys
        .where((id) => !storedIds.contains(id))
        .toList();
    if (missingIds.isEmpty && !hasObsolete && orphanIds.isEmpty) return;

    final rows = <ThoughtEmbeddingsCompanion>[];
    for (final thoughtId in missingIds) {
      final vector = await _embeddings.embed(documents[thoughtId]!);
      rows.add(
        _embeddingCompanion(thoughtId: thoughtId, values: vector, now: now),
      );
    }
    if (rows.isNotEmpty) {
      await thoughts.upsertEmbeddings(rows);
    }
    if (orphanIds.isNotEmpty) {
      await thoughts.deleteEmbeddingsForThoughtIds(orphanIds);
    }
    await thoughts.deleteOtherEmbeddings(
      modelName: _embeddings.modelName,
      embeddingVersion: _embeddings.embeddingVersion,
    );
  }

  ThoughtEmbeddingsCompanion _embeddingCompanion({
    required String thoughtId,
    required List<double> values,
    required DateTime now,
  }) {
    final record = encodeEmbeddingRecord(
      thoughtId: thoughtId,
      modelName: _embeddings.modelName,
      embeddingVersion: _embeddings.embeddingVersion,
      values: values,
    );
    return ThoughtEmbeddingsCompanion.insert(
      thoughtId: record.thoughtId,
      modelName: record.modelName,
      embeddingVersion: record.embeddingVersion,
      dimensions: record.dimensions,
      vector: record.vector,
      createdAt: now,
    );
  }

  /// Re-runs emotion inference for a single thought. User overrides are
  /// preserved by [ThoughtRepository.updateInferredEmotion].
  Future<Thought> refreshEmotion(String thoughtId) async {
    final thought = await thoughts.getThought(thoughtId);
    if (thought.isUserEmotion || thought.content == null) return thought;
    final result = await _emotionInference.infer(thought.content!);
    return thoughts.updateInferredEmotion(
      thoughtId,
      result.emotion,
      result.confidence,
    );
  }
}
