import '../domain/edge.dart';
import '../domain/thought.dart';

/// Optional pass layered on top of deterministic inference.
///
/// Implementations return suggestions only. They never mutate thoughts,
/// accept/reject edges, or make network calls without explicit opt-in.
abstract class InferenceEnricher {
  String get name;

  List<EdgeSuggestion> enrich(
    List<Thought> thoughts,
    List<EdgeSuggestion> suggestions,
  );
}

/// Phase 1 default: deterministic inference only, zero network calls.
class NoOpEnricher implements InferenceEnricher {
  const NoOpEnricher();

  @override
  String get name => 'noop';

  @override
  List<EdgeSuggestion> enrich(
    List<Thought> thoughts,
    List<EdgeSuggestion> suggestions,
  ) => const [];
}

/// Returns the configured enricher.
///
/// Even when the local preference flag is set, the no-op adapter is returned
/// until an explicit opt-in provider is implemented and approved.
InferenceEnricher buildEnricher({bool llmEnabled = false}) {
  // ignore: unnecessary_statements
  llmEnabled;
  return const NoOpEnricher();
}
