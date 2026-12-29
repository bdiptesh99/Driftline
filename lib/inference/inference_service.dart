import '../core/clock.dart';
import '../core/ids.dart';
import '../data/db/app_database.dart';
import '../data/repositories/edge_repository.dart';
import '../data/repositories/thought_repository.dart';
import '../domain/edge.dart';
import '../domain/thought.dart';
import '../domain/vent.dart';
import '../lenses/temperature_lens.dart';
import 'deterministic_embeddings.dart';
import 'edge_rules.dart';
import 'embeddings_adapter.dart';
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
/// All inference is local and deterministic in Phase 1. Any optional enricher
/// returns suggestions only; it cannot mutate raw thoughts or accepted edges.
class InferenceService {
  InferenceService({
    required this.thoughts,
    required this.edges,
    required this.clock,
    this.config = const InferenceConfig(),
    EmbeddingsAdapter? embeddings,
    InferenceEnricher? enricher,
    this.windowDays = 30,
  }) : embeddings = embeddings ?? DeterministicEmbeddingsAdapter(),
       enricher = enricher ?? const NoOpEnricher();

  final ThoughtRepository thoughts;
  final EdgeRepository edges;
  final Clock clock;
  final InferenceConfig config;
  final EmbeddingsAdapter embeddings;
  final InferenceEnricher enricher;
  final int windowDays;

  String get inferenceVersion => config.inferenceVersion;

  /// Records a plain thought without running inference (fixture/import helper).
  Future<Thought> recordThought(
    String content, {
    int? temperature,
    required DateTime createdAt,
    ThoughtSource source = ThoughtSource.fixture,
  }) async {
    final clean = validateThoughtContent(content);
    validateTemperature(temperature);
    final classification = classifyState(clean);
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
      source: source,
    );
  }

  /// Capture entry point: validates input, stores raw/pulse/sealed data, then
  /// recomputes local suggestions and embeddings.
  Future<Thought> captureThought({
    required String content,
    int? temperature,
    VentMode ventMode = VentMode.none,
    String? emotion,
    DateTime? now,
  }) async {
    final effectiveNow = ensureUtc(now ?? clock.now());
    final clean = validateThoughtContent(content);
    validateTemperature(temperature);
    final classification = classifyState(clean);
    final inferredTemperature = estimateTemperatureFrom(
      state: classification.state,
      content: clean,
    );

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
          source: ThoughtSource.capture,
        );
      case VentMode.burn:
        // Literal text stays in memory only to derive the pulse.
        final pulse = deriveVentPulse(clean, emotion: emotion);
        recorded = await thoughts.insertBurnedVent(
          pulse: pulse,
          state: classification.state,
          stateOrigin: StateOrigin.inferred,
          stateConfidence: classification.confidence,
          inferredTemperature: inferredTemperature,
          inferenceVersion: inferenceVersion,
          createdAt: effectiveNow,
          temperature: temperature,
          source: ThoughtSource.capture,
        );
      case VentMode.seal:
        final pulse = deriveVentPulse(clean, emotion: emotion);
        recorded = await thoughts.insertSealedVent(
          content: clean,
          pulse: pulse,
          state: classification.state,
          stateOrigin: StateOrigin.inferred,
          stateConfidence: classification.confidence,
          inferredTemperature: inferredTemperature,
          inferenceVersion: inferenceVersion,
          createdAt: effectiveNow,
          temperature: temperature,
          source: ThoughtSource.capture,
        );
    }

    await runInference(now: effectiveNow);
    return thoughts.getThought(recorded.id);
  }

  /// Runs edge suggestion inference over the 30-day window and refreshes
  /// deterministic embeddings. Accepted/rejected edges are never overwritten.
  Future<InferenceRunResult> runInference({DateTime? now}) async {
    final effectiveNow = ensureUtc(now ?? clock.now());
    final since = effectiveNow.subtract(Duration(days: windowDays));
    final windowThoughts = await thoughts.listThoughts(
      since: since,
      until: effectiveNow,
    );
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
    await _refreshEmbeddings(effectiveNow);
    return InferenceRunResult(
      thoughtCount: windowThoughts.length,
      suggestionCount: suggestions.length,
      inferenceVersion: inferenceVersion,
      enricher: enricher.name,
    );
  }

  Future<void> _refreshEmbeddings(DateTime now) async {
    final activeThoughts = await thoughts.listThoughts();
    final documents = <String, String>{
      for (final thought in activeThoughts)
        if (thought.content != null) thought.id: thought.content!,
    };
    final rows = <ThoughtEmbeddingsCompanion>[];
    if (embeddings is DeterministicEmbeddingsAdapter) {
      final result = (embeddings as DeterministicEmbeddingsAdapter)
          .embedCorpusWithVocabulary(documents);
      for (final entry in result.vectors.entries) {
        final record = encodeEmbeddingRecord(
          thoughtId: entry.key,
          modelName: embeddings.modelName,
          embeddingVersion: embeddings.embeddingVersion,
          values: entry.value,
        );
        rows.add(
          ThoughtEmbeddingsCompanion.insert(
            thoughtId: record.thoughtId,
            modelName: record.modelName,
            embeddingVersion: record.embeddingVersion,
            dimensions: record.dimensions,
            vector: record.vector,
            createdAt: now,
          ),
        );
      }
    } else {
      final vectors = embeddings.embedCorpus(documents);
      for (final entry in vectors.entries) {
        final record = encodeEmbeddingRecord(
          thoughtId: entry.key,
          modelName: embeddings.modelName,
          embeddingVersion: embeddings.embeddingVersion,
          values: entry.value,
        );
        rows.add(
          ThoughtEmbeddingsCompanion.insert(
            thoughtId: record.thoughtId,
            modelName: record.modelName,
            embeddingVersion: record.embeddingVersion,
            dimensions: record.dimensions,
            vector: record.vector,
            createdAt: now,
          ),
        );
      }
    }
    await thoughts.replaceEmbeddingsForModel(
      modelName: embeddings.modelName,
      embeddingVersion: embeddings.embeddingVersion,
      rows: rows,
    );
  }
}
