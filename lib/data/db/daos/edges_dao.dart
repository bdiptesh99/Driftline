import 'package:drift/drift.dart';

import '../app_database.dart';

class EdgesDao {
  EdgesDao(this.db);

  final AppDatabase db;

  Future<EdgeRow?> findById(String id) {
    return (db.select(
      db.edges,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
  }

  Future<EdgeRow?> findBySignature({
    required String fromThoughtId,
    required String toThoughtId,
    required String kind,
  }) {
    return (db.select(db.edges)..where(
          (e) =>
              e.fromThoughtId.equals(fromThoughtId) &
              e.toThoughtId.equals(toThoughtId) &
              e.kind.equals(kind),
        ))
        .getSingleOrNull();
  }

  Future<List<EdgeRow>> listEdges({
    String? status,
    bool includeDeleted = false,
  }) {
    final query = db.select(db.edges);
    if (!includeDeleted) {
      query.where((e) => e.isDeleted.equals(false));
    }
    if (status != null) {
      query.where((e) => e.status.equals(status));
    }
    query.orderBy([
      (e) => OrderingTerm.asc(e.createdAt),
      (e) => OrderingTerm.asc(e.id),
    ]);
    return query.get();
  }

  Future<void> insertEdge(EdgesCompanion row) => db.into(db.edges).insert(row);

  Future<void> updateEdge(String id, EdgesCompanion row) async {
    await (db.update(db.edges)..where((e) => e.id.equals(id))).write(row);
  }
}
