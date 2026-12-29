enum EdgeKind {
  echoes('echoes', 'Echoes', 'a shared theme returning'),
  pullsToward(
    'pulls_toward',
    'Pulls toward',
    'an earlier thought leaning into a later decision',
  ),
  rubsAgainst('rubs_against', 'Rubs against', 'friction on a shared theme'),
  steadies(
    'steadies',
    'Steadies',
    'a later reflection calming an earlier tension',
  );

  const EdgeKind(this.wire, this.label, this.blurb);
  final String wire;
  final String label;
  final String blurb;

  static EdgeKind fromWire(String value) =>
      EdgeKind.values.firstWhere((kind) => kind.wire == value);
}

enum EdgeStatus {
  suggested('suggested', 'Suggested'),
  accepted('accepted', 'Accepted'),
  rejected('rejected', 'Dismissed');

  const EdgeStatus(this.wire, this.label);
  final String wire;
  final String label;

  static EdgeStatus fromWire(String value) =>
      EdgeStatus.values.firstWhere((status) => status.wire == value);
}

/// Inference candidate before persistence. Never carries a decided status.
class EdgeSuggestion {
  const EdgeSuggestion({
    required this.fromThoughtId,
    required this.toThoughtId,
    required this.kind,
    required this.method,
    required this.confidence,
    required this.inferenceVersion,
    required this.reason,
    this.evidence = const {},
  });

  final String fromThoughtId;
  final String toThoughtId;
  final EdgeKind kind;
  final String method;
  final double confidence;
  final String inferenceVersion;
  final String reason;
  final Map<String, Object?> evidence;

  EdgeSuggestion copyWith({
    String? fromThoughtId,
    String? toThoughtId,
    EdgeKind? kind,
    String? method,
    double? confidence,
    String? inferenceVersion,
    String? reason,
    Map<String, Object?>? evidence,
  }) {
    return EdgeSuggestion(
      fromThoughtId: fromThoughtId ?? this.fromThoughtId,
      toThoughtId: toThoughtId ?? this.toThoughtId,
      kind: kind ?? this.kind,
      method: method ?? this.method,
      confidence: confidence ?? this.confidence,
      inferenceVersion: inferenceVersion ?? this.inferenceVersion,
      reason: reason ?? this.reason,
      evidence: evidence ?? this.evidence,
    );
  }
}

class Edge {
  const Edge({
    required this.id,
    required this.fromThoughtId,
    required this.toThoughtId,
    required this.kind,
    required this.status,
    required this.method,
    required this.confidence,
    required this.inferenceVersion,
    required this.reason,
    required this.evidence,
    required this.createdAt,
    required this.updatedAt,
    required this.decidedAt,
    required this.isDeleted,
  });

  final String id;
  final String fromThoughtId;
  final String toThoughtId;
  final EdgeKind kind;
  final EdgeStatus status;
  final String method;
  final double confidence;
  final String inferenceVersion;
  final String reason;
  final Map<String, Object?> evidence;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? decidedAt;
  final bool isDeleted;

  bool get isSuggested => status == EdgeStatus.suggested;
  bool get isAccepted => status == EdgeStatus.accepted;
  bool get isRejected => status == EdgeStatus.rejected;

  /// A non-rejected, non-deleted edge is active in the lenses.
  bool get isActive => !isDeleted && status != EdgeStatus.rejected;

  Edge copyWith({
    String? id,
    String? fromThoughtId,
    String? toThoughtId,
    EdgeKind? kind,
    EdgeStatus? status,
    String? method,
    double? confidence,
    String? inferenceVersion,
    String? reason,
    Map<String, Object?>? evidence,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? decidedAt,
    bool clearDecidedAt = false,
    bool? isDeleted,
  }) {
    return Edge(
      id: id ?? this.id,
      fromThoughtId: fromThoughtId ?? this.fromThoughtId,
      toThoughtId: toThoughtId ?? this.toThoughtId,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      method: method ?? this.method,
      confidence: confidence ?? this.confidence,
      inferenceVersion: inferenceVersion ?? this.inferenceVersion,
      reason: reason ?? this.reason,
      evidence: evidence ?? this.evidence,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      decidedAt: clearDecidedAt ? null : (decidedAt ?? this.decidedAt),
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}

class EdgeNotFound implements Exception {
  const EdgeNotFound(this.id);
  final String id;

  @override
  String toString() => 'Edge not found: $id';
}
