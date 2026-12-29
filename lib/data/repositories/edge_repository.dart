import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../core/ids.dart';
import '../../domain/edge.dart';
import '../db/app_database.dart';
import '../db/conversions.dart';
import '../db/daos/edges_dao.dart';

class EdgeRepository {
  EdgeRepository(this.db, this.clock) : _edges = EdgesDao(db);

  final AppDatabase db;
  final Clock clock;
  final EdgesDao _edges;

  Future<Edge?> findEdge(String id, {bool includeDeleted = true}) async {
    final row = await _edges.findById(id);
    if (row == null) return null;
    if (row.isDeleted && !includeDeleted) return null;
    return edgeFromRow(row);
  }

  Future<Edge?> findEdgeBySignature({
    required String fromThoughtId,
    required String toThoughtId,
    required EdgeKind kind,
  }) async {
    final row = await _edges.findBySignature(
      fromThoughtId: fromThoughtId,
      toThoughtId: toThoughtId,
      kind: kind.wire,
    );
    return row == null ? null : edgeFromRow(row);
  }

  Future<Edge> getEdge(String id, {bool includeDeleted = true}) async {
    final edge = await findEdge(id, includeDeleted: includeDeleted);
    if (edge == null) throw EdgeNotFound(id);
    return edge;
  }

  Future<List<Edge>> listEdges({
    EdgeStatus? status,
    bool includeDeleted = false,
  }) async {
    final rows = await _edges.listEdges(
      status: status?.wire,
      includeDeleted: includeDeleted,
    );
    return [for (final row in rows) edgeFromRow(row)];
  }

  /// Suffix form for symmetry with [listEdges] callers.
  Future<List<Edge>> listEdgesWithDeleted() => listEdges(includeDeleted: true);

  /// Inference only ever creates `suggested` edges or refreshes edges that
  /// are still `suggested`. Accepted and rejected decisions are sticky.
  Future<void> upsertSuggestions(
    List<EdgeSuggestion> suggestions, {
    DateTime? now,
  }) async {
    if (suggestions.isEmpty) return;
    final timestamp = ensureUtc(now ?? clock.now());
    await db.transaction(() async {
      for (final suggestion in suggestions) {
        if (suggestion.fromThoughtId == suggestion.toThoughtId) {
          throw ArgumentError('Edges cannot connect a thought to itself');
        }
        final fromExists = await _edgeEndpointExists(suggestion.fromThoughtId);
        final toExists = await _edgeEndpointExists(suggestion.toThoughtId);
        if (!fromExists || !toExists) {
          throw ArgumentError('Edge endpoint thought does not exist');
        }
        final existing = await _edges.findBySignature(
          fromThoughtId: suggestion.fromThoughtId,
          toThoughtId: suggestion.toThoughtId,
          kind: suggestion.kind.wire,
        );
        if (existing == null) {
          await _edges.insertEdge(
            EdgesCompanion.insert(
              id: newUuid(),
              fromThoughtId: suggestion.fromThoughtId,
              toThoughtId: suggestion.toThoughtId,
              kind: suggestion.kind.wire,
              status: EdgeStatus.suggested.wire,
              method: suggestion.method,
              confidence: suggestion.confidence,
              inferenceVersion: suggestion.inferenceVersion,
              reason: suggestion.reason,
              evidenceJson: encodeEvidence(suggestion.evidence),
              createdAt: timestamp,
              updatedAt: timestamp,
            ),
          );
        } else if (existing.status == EdgeStatus.suggested.wire &&
            !existing.isDeleted) {
          await _edges.updateEdge(
            existing.id,
            EdgesCompanion(
              method: Value(suggestion.method),
              confidence: Value(suggestion.confidence),
              inferenceVersion: Value(suggestion.inferenceVersion),
              reason: Value(suggestion.reason),
              evidenceJson: Value(encodeEvidence(suggestion.evidence)),
              updatedAt: Value(timestamp),
            ),
          );
        }
      }
    });
  }

  Future<bool> _edgeEndpointExists(String thoughtId) async {
    final row = await (db.select(
      db.thoughts,
    )..where((t) => t.id.equals(thoughtId))).getSingleOrNull();
    return row != null;
  }

  /// Inserts an imported edge preserving its bundle id and metadata.
  Future<Edge> insertEdgeRecord(Edge edge) async {
    await _edges.insertEdge(
      EdgesCompanion.insert(
        id: edge.id,
        fromThoughtId: edge.fromThoughtId,
        toThoughtId: edge.toThoughtId,
        kind: edge.kind.wire,
        status: edge.status.wire,
        method: edge.method,
        confidence: edge.confidence,
        inferenceVersion: edge.inferenceVersion,
        reason: edge.reason,
        evidenceJson: encodeEvidence(edge.evidence),
        createdAt: edge.createdAt,
        updatedAt: edge.updatedAt,
        decidedAt: Value(edge.decidedAt),
        isDeleted: Value(edge.isDeleted),
      ),
    );
    return getEdge(edge.id);
  }

  /// Replaces an existing edge row with merged import values.
  Future<Edge> overwriteEdge(Edge edge) async {
    final existing = await _edges.findById(edge.id);
    if (existing == null) throw EdgeNotFound(edge.id);
    await _edges.updateEdge(
      edge.id,
      EdgesCompanion(
        fromThoughtId: Value(edge.fromThoughtId),
        toThoughtId: Value(edge.toThoughtId),
        kind: Value(edge.kind.wire),
        status: Value(edge.status.wire),
        method: Value(edge.method),
        confidence: Value(edge.confidence),
        inferenceVersion: Value(edge.inferenceVersion),
        reason: Value(edge.reason),
        evidenceJson: Value(encodeEvidence(edge.evidence)),
        createdAt: Value(edge.createdAt),
        updatedAt: Value(edge.updatedAt),
        decidedAt: Value(edge.decidedAt),
        isDeleted: Value(edge.isDeleted),
      ),
    );
    return getEdge(edge.id);
  }

  /// Accept or dismiss a suggested edge. Only the quiet inspector calls this.
  Future<Edge> decideEdge(String id, EdgeStatus status, {DateTime? now}) async {
    if (status != EdgeStatus.accepted && status != EdgeStatus.rejected) {
      throw ArgumentError('Edge decision must be accepted or rejected');
    }
    final timestamp = ensureUtc(now ?? clock.now());
    final existing = await _edges.findById(id);
    if (existing == null) throw EdgeNotFound(id);
    await _edges.updateEdge(
      id,
      EdgesCompanion(
        status: Value(status.wire),
        decidedAt: Value(timestamp),
        updatedAt: Value(timestamp),
      ),
    );
    return getEdge(id);
  }
}
