import '../../domain/edge.dart';
import '../../domain/thought.dart';
import 'edge_repository.dart';
import 'thought_repository.dart';

class LensData {
  const LensData({required this.thoughts, required this.edges});

  final List<Thought> thoughts;
  final List<Edge> edges;
}

/// Loads raw thoughts plus edges for the four 30-day lens projections.
class LensRepository {
  LensRepository({required this.thoughts, required this.edges});

  final ThoughtRepository thoughts;
  final EdgeRepository edges;

  Future<LensData> load({DateTime? since, DateTime? until}) async {
    final loadedThoughts = await thoughts.listThoughts(
      since: since,
      until: until,
    );
    final loadedEdges = await edges.listEdges();
    return LensData(thoughts: loadedThoughts, edges: loadedEdges);
  }
}
