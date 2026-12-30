import '../../domain/edge.dart';
import '../../domain/emotion.dart';
import '../../domain/thought.dart';
import '../../domain/vent.dart';
import '../../core/json.dart';
import 'app_database.dart';

Thought thoughtFromRows({
  required ThoughtRow row,
  required ThoughtDerivedData derived,
  VentPulseRow? pulse,
}) {
  return Thought(
    id: row.id,
    content: row.content,
    contentHash: row.contentHash,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
    isDeleted: row.isDeleted,
    source: ThoughtSource.fromWire(row.source),
    temperature: row.temperature,
    ventMode: VentMode.fromWire(row.ventMode),
    emotion:
        RawEmotion.tryParse(row.emotion) ??
        legacyTemperatureToEmotion(row.temperature),
    emotionOrigin: EmotionOrigin.fromWire(row.emotionOrigin),
    emotionConfidence: row.emotionConfidence,
    state: ThoughtState.fromWire(derived.state),
    stateOrigin: StateOrigin.fromWire(derived.stateOrigin),
    stateConfidence: derived.stateConfidence,
    inferredTemperature: derived.inferredTemperature,
    inferenceVersion: derived.inferenceVersion,
    stateUpdatedAt: derived.updatedAt.toUtc(),
    pulse: pulse == null
        ? null
        : VentPulse(
            thoughtId: pulse.thoughtId,
            pulseAt: pulse.pulseAt.toUtc(),
            emotion: pulse.emotion,
            intensityBoost: pulse.intensityBoost,
          ),
  );
}

Edge edgeFromRow(EdgeRow row) {
  return Edge(
    id: row.id,
    fromThoughtId: row.fromThoughtId,
    toThoughtId: row.toThoughtId,
    kind: EdgeKind.fromWire(row.kind),
    status: EdgeStatus.fromWire(row.status),
    method: row.method,
    confidence: row.confidence,
    inferenceVersion: row.inferenceVersion,
    reason: row.reason,
    evidence: decodeEvidence(row.evidenceJson),
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
    decidedAt: row.decidedAt?.toUtc(),
    isDeleted: row.isDeleted,
  );
}

/// Stable canonical text stored in `edges.evidence_json`.
String encodeEvidence(Map<String, Object?> evidence) =>
    canonicalJsonEncode(evidence);
