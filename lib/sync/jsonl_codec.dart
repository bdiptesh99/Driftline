import 'dart:convert';

import '../core/formatting.dart';
import '../core/ids.dart';
import '../domain/edge.dart';
import '../domain/thought.dart';
import '../domain/vent.dart';

const int bundleSchemaVersion = 1;
const String bundleGenerator = 'driftline-flutter-phase1';
const String defaultInferenceVersion = 'v0-rules-1';

class BundleFormatException implements Exception {
  const BundleFormatException(this.message);
  final String message;

  @override
  String toString() => 'BundleFormatException: $message';
}

class BundleHeader {
  const BundleHeader({
    required this.schemaVersion,
    required this.exportedAt,
    required this.inferenceVersion,
    required this.generator,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final String inferenceVersion;
  final String generator;
}

class BundleThought {
  const BundleThought({
    required this.id,
    required this.content,
    required this.contentHash,
    required this.createdAt,
    required this.updatedAt,
    required this.isDeleted,
    required this.source,
    required this.temperature,
    required this.ventMode,
  });

  final String id;
  final String? content;
  final String? contentHash;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final ThoughtSource source;
  final int? temperature;
  final VentMode ventMode;

  bool get isVent => ventMode != VentMode.none;
}

class BundlePulse {
  const BundlePulse({
    required this.thoughtId,
    required this.pulseAt,
    required this.emotion,
    required this.intensityBoost,
  });

  final String thoughtId;
  final DateTime pulseAt;
  final String emotion;
  final double intensityBoost;
}

class BundleStateOverride {
  const BundleStateOverride({
    required this.thoughtId,
    required this.state,
    required this.updatedAt,
    required this.inferenceVersion,
    required this.inferredTemperature,
  });

  final String thoughtId;
  final ThoughtState state;
  final DateTime updatedAt;
  final String inferenceVersion;
  final double? inferredTemperature;
}

class DecodedBundle {
  const DecodedBundle({
    required this.header,
    required this.thoughts,
    required this.pulses,
    required this.userStates,
    required this.edges,
    required this.warnings,
    required this.footerThoughtCount,
    required this.footerEdgeCount,
  });

  final BundleHeader header;
  final List<BundleThought> thoughts;
  final List<BundlePulse> pulses;
  final List<BundleStateOverride> userStates;
  final List<Edge> edges;
  final List<String> warnings;
  final int? footerThoughtCount;
  final int? footerEdgeCount;
}

/// Encodes and validates the Phase 1 JSONL sync bundle.
///
/// Privacy rules live here:
/// - Burned and sealed thoughts never include `content` or `content_hash`.
/// - Sealed hidden text is never a bundle line.
/// - Derived rows (embeddings, lenses, inferred states) are recomputed locally.
class JsonlBundleCodec {
  const JsonlBundleCodec();

  String encode({
    required List<Thought> thoughts,
    required List<Edge> edges,
    required DateTime exportedAt,
    String inferenceVersion = defaultInferenceVersion,
    String generator = bundleGenerator,
  }) {
    final orderedThoughts = [...thoughts]
      ..sort((a, b) {
        final byTime = a.createdAt.compareTo(b.createdAt);
        if (byTime != 0) return byTime;
        return a.id.compareTo(b.id);
      });
    final orderedEdges = [...edges]
      ..sort((a, b) {
        final byTime = a.createdAt.compareTo(b.createdAt);
        if (byTime != 0) return byTime;
        return a.id.compareTo(b.id);
      });

    final lines = <String>[];
    lines.add(
      jsonEncode({
        'type': 'bundle_header',
        'schema_version': bundleSchemaVersion,
        'exported_at': formatUtcIso(exportedAt),
        'inference_version': inferenceVersion,
        'generator': generator,
      }),
    );

    for (final thought in orderedThoughts) {
      final line = <String, Object?>{'type': 'thought', 'id': thought.id};
      if (thought.ventMode == VentMode.none) {
        line['content'] = thought.content;
        line['content_hash'] =
            thought.contentHash ?? contentHash(thought.content ?? '');
      }
      line.addAll({
        'created_at': formatUtcIso(thought.createdAt),
        'updated_at': formatUtcIso(thought.updatedAt),
        'is_deleted': thought.isDeleted,
        'source': thought.source.wire,
        'temperature': thought.temperature,
        'vent_mode': thought.ventMode.wire,
      });
      lines.add(jsonEncode(line));

      if (thought.ventMode != VentMode.none && thought.pulse != null) {
        final pulse = thought.pulse!;
        lines.add(
          jsonEncode({
            'type': 'vent_pulse',
            'thought_id': thought.id,
            'pulse_at': formatUtcIso(pulse.pulseAt),
            'emotion': pulse.emotion,
            'intensity_boost': pulse.intensityBoost,
          }),
        );
      }
      if (thought.stateOrigin == StateOrigin.user) {
        lines.add(
          jsonEncode({
            'type': 'thought_state',
            'thought_id': thought.id,
            'state': thought.state.wire,
            'state_origin': StateOrigin.user.wire,
            'state_confidence': null,
            'inferred_temperature': thought.inferredTemperature,
            'inference_version': thought.inferenceVersion.isEmpty
                ? inferenceVersion
                : thought.inferenceVersion,
            'updated_at': formatUtcIso(
              thought.stateUpdatedAt ?? thought.updatedAt,
            ),
          }),
        );
      }
    }

    for (final edge in orderedEdges) {
      lines.add(
        jsonEncode({
          'type': 'edge',
          'id': edge.id,
          'from_thought_id': edge.fromThoughtId,
          'to_thought_id': edge.toThoughtId,
          'kind': edge.kind.wire,
          'status': edge.status.wire,
          'method': edge.method,
          'confidence': edge.confidence,
          'inference_version': edge.inferenceVersion,
          'reason': edge.reason,
          'evidence': edge.evidence,
          'created_at': formatUtcIso(edge.createdAt),
          'updated_at': formatUtcIso(edge.updatedAt),
          'decided_at': edge.decidedAt == null
              ? null
              : formatUtcIso(edge.decidedAt!),
          'is_deleted': edge.isDeleted,
        }),
      );
    }

    lines.add(
      jsonEncode({
        'type': 'bundle_footer',
        'thought_count': orderedThoughts.length,
        'edge_count': orderedEdges.length,
      }),
    );
    return '${lines.join('\n')}\n';
  }

  DecodedBundle decode(String input) {
    final rawLines = input.split(RegExp(r'\r?\n'));
    final nonEmpty = <({int lineNumber, String text})>[];
    for (var i = 0; i < rawLines.length; i++) {
      final text = rawLines[i].trim();
      if (text.isEmpty) continue;
      nonEmpty.add((lineNumber: i + 1, text: text));
    }
    if (nonEmpty.isEmpty) {
      throw const BundleFormatException('The bundle is empty.');
    }

    final warnings = <String>[];
    Map<String, Object?> parseObject(String text, int lineNumber) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is! Map<String, Object?>) {
          throw const FormatException('Line is not a JSON object.');
        }
        return decoded;
      } on FormatException catch (error) {
        throw BundleFormatException(
          'Line $lineNumber is not valid JSON: ${error.message}',
        );
      }
    }

    final headerMap = parseObject(
      nonEmpty.first.text,
      nonEmpty.first.lineNumber,
    );
    if (headerMap['type'] != 'bundle_header') {
      throw const BundleFormatException(
        'The bundle must start with a bundle_header line.',
      );
    }
    final header = _decodeHeader(headerMap);

    final footerMap =
        nonEmpty.length > 1 &&
            parseObject(nonEmpty.last.text, nonEmpty.last.lineNumber)['type'] ==
                'bundle_footer'
        ? parseObject(nonEmpty.last.text, nonEmpty.last.lineNumber)
        : null;
    if (footerMap == null) {
      warnings.add(
        'Bundle has no bundle_footer line; counts were not checked.',
      );
    }

    final bodyEnd = footerMap == null ? nonEmpty.length : nonEmpty.length - 1;
    final thoughts = <BundleThought>[];
    final pulses = <BundlePulse>[];
    final userStates = <BundleStateOverride>[];
    final edges = <Edge>[];

    for (var index = 1; index < bodyEnd; index++) {
      final entry = nonEmpty[index];
      final map = parseObject(entry.text, entry.lineNumber);
      final type = map['type'];
      switch (type) {
        case 'thought':
          thoughts.add(_decodeThought(map, entry.lineNumber, warnings));
        case 'vent_pulse':
          pulses.add(_decodePulse(map, entry.lineNumber));
        case 'thought_state':
          final stateLine = _decodeState(map, entry.lineNumber, warnings);
          if (stateLine != null) userStates.add(stateLine);
        case 'edge':
          edges.add(_decodeEdge(map, entry.lineNumber));
        case 'bundle_header':
          throw BundleFormatException(
            'Unexpected bundle_header at line ${entry.lineNumber}.',
          );
        case 'bundle_footer':
          throw BundleFormatException(
            'Unexpected bundle_footer at line ${entry.lineNumber}.',
          );
        default:
          throw BundleFormatException(
            'Unknown line type "$type" at line ${entry.lineNumber}.',
          );
      }
    }

    final footerThoughtCount = footerMap?['thought_count'];
    final footerEdgeCount = footerMap?['edge_count'];
    if (footerApproxMismatch(footerThoughtCount, thoughts.length)) {
      warnings.add(
        'Footer thought_count $footerThoughtCount does not match '
        '${thoughts.length} thought lines.',
      );
    }
    if (footerApproxMismatch(footerEdgeCount, edges.length)) {
      warnings.add(
        'Footer edge_count $footerEdgeCount does not match '
        '${edges.length} edge lines.',
      );
    }

    return DecodedBundle(
      header: header,
      thoughts: thoughts,
      pulses: pulses,
      userStates: userStates,
      edges: edges,
      warnings: warnings,
      footerThoughtCount: footerThoughtCount is int ? footerThoughtCount : null,
      footerEdgeCount: footerEdgeCount is int ? footerEdgeCount : null,
    );
  }

  bool footerApproxMismatch(Object? value, int actual) {
    if (value == null) return false;
    return value is! int || value != actual;
  }

  BundleHeader _decodeHeader(Map<String, Object?> map) {
    final version = map['schema_version'];
    if (version != bundleSchemaVersion) {
      throw BundleFormatException(
        'Unsupported bundle schema_version: $version '
        '(expected $bundleSchemaVersion).',
      );
    }
    final exportedAt = tryParseUtc(map['exported_at']);
    if (exportedAt == null) {
      throw const BundleFormatException(
        'bundle_header has an invalid exported_at timestamp.',
      );
    }
    return BundleHeader(
      schemaVersion: bundleSchemaVersion,
      exportedAt: exportedAt,
      inferenceVersion: _stringOr(
        map['inference_version'],
        defaultInferenceVersion,
      ),
      generator: _stringOr(map['generator'], 'unknown'),
    );
  }

  BundleThought _decodeThought(
    Map<String, Object?> map,
    int lineNumber,
    List<String> warnings,
  ) {
    final id = _requireString(map, 'id', lineNumber);
    final ventWire = _stringOr(map['vent_mode'], 'none');
    final VentMode ventMode;
    try {
      ventMode = VentMode.fromWire(ventWire);
    } catch (_) {
      throw BundleFormatException(
        'Line $lineNumber has an invalid vent_mode "$ventWire".',
      );
    }
    String? content;
    String? hash;
    if (ventMode == VentMode.none) {
      final rawContent = map['content'];
      if (rawContent is! String || rawContent.trim().isEmpty) {
        throw BundleFormatException(
          'Thought line $lineNumber is missing content.',
        );
      }
      content = validateThoughtContent(rawContent);
      final expectedHash = contentHash(content);
      final incomingHash = map['content_hash'];
      if (incomingHash is String && incomingHash.isNotEmpty) {
        if (incomingHash.toLowerCase() != expectedHash) {
          throw BundleFormatException(
            'Thought line $lineNumber content_hash does not match content.',
          );
        }
      } else if (incomingHash != null) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid content_hash.',
        );
      }
      hash = expectedHash;
    } else {
      // Burned/sealed vents never carry literal content. Ignore if present so a
      // stray field can never reach storage, and warn.
      if (map.containsKey('content') || map.containsKey('content_hash')) {
        warnings.add(
          'Ignored literal content fields on vented thought at line '
          '$lineNumber.',
        );
      }
    }

    final createdAt = _requireDate(map, 'created_at', lineNumber);
    final updatedAt = _requireDate(map, 'updated_at', lineNumber);
    final sourceWire = _stringOr(map['source'], ThoughtSource.import.wire);
    final temperatureRaw = map['temperature'];
    int? temperature;
    if (temperatureRaw != null) {
      if (temperatureRaw is! int || temperatureRaw < 1 || temperatureRaw > 5) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid temperature.',
        );
      }
      temperature = temperatureRaw;
    }
    final isDeleted = map['is_deleted'];
    if (isDeleted != null && isDeleted is! bool) {
      throw BundleFormatException(
        'Thought line $lineNumber has an invalid is_deleted flag.',
      );
    }

    return BundleThought(
      id: id,
      content: content,
      contentHash: hash,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isDeleted: isDeleted == true,
      source: ThoughtSource.fromWire(sourceWire),
      temperature: temperature,
      ventMode: ventMode,
    );
  }

  BundlePulse _decodePulse(Map<String, Object?> map, int lineNumber) {
    final thoughtId = _requireString(map, 'thought_id', lineNumber);
    final pulseAt = _requireDate(map, 'pulse_at', lineNumber);
    final emotion = _requireString(map, 'emotion', lineNumber);
    final boostRaw = map['intensity_boost'];
    if (boostRaw is! num || boostRaw < 0 || boostRaw > 1) {
      throw BundleFormatException(
        'vent_pulse line $lineNumber has an invalid intensity_boost.',
      );
    }
    return BundlePulse(
      thoughtId: thoughtId,
      pulseAt: pulseAt,
      emotion: emotion,
      intensityBoost: boostRaw.toDouble(),
    );
  }

  BundleStateOverride? _decodeState(
    Map<String, Object?> map,
    int lineNumber,
    List<String> warnings,
  ) {
    final thoughtId = _requireString(map, 'thought_id', lineNumber);
    final origin = _stringOr(map['state_origin'], StateOrigin.inferred.wire);
    if (origin != StateOrigin.user.wire) {
      warnings.add(
        'Ignored inferred thought_state at line $lineNumber '
        '(only user overrides are imported).',
      );
      return null;
    }
    final stateWire = _requireString(map, 'state', lineNumber);
    final ThoughtState state;
    try {
      state = ThoughtState.fromWire(stateWire);
    } catch (_) {
      throw BundleFormatException(
        'thought_state line $lineNumber has an invalid state "$stateWire".',
      );
    }
    final updatedAt = _requireDate(map, 'updated_at', lineNumber);
    final inferredRaw = map['inferred_temperature'];
    double? inferredTemperature;
    if (inferredRaw != null) {
      if (inferredRaw is! num) {
        throw BundleFormatException(
          'thought_state line $lineNumber has an invalid inferred_temperature.',
        );
      }
      inferredTemperature = inferredRaw.toDouble();
    }
    return BundleStateOverride(
      thoughtId: thoughtId,
      state: state,
      updatedAt: updatedAt,
      inferenceVersion: _stringOr(
        map['inference_version'],
        defaultInferenceVersion,
      ),
      inferredTemperature: inferredTemperature,
    );
  }

  Edge _decodeEdge(Map<String, Object?> map, int lineNumber) {
    final id = _requireString(map, 'id', lineNumber);
    final from = _requireString(map, 'from_thought_id', lineNumber);
    final to = _requireString(map, 'to_thought_id', lineNumber);
    if (from == to) {
      throw BundleFormatException(
        'Edge line $lineNumber connects a thought to itself.',
      );
    }
    final kindWire = _requireString(map, 'kind', lineNumber);
    final statusWire = _requireString(map, 'status', lineNumber);
    final EdgeKind kind;
    final EdgeStatus status;
    try {
      kind = EdgeKind.fromWire(kindWire);
      status = EdgeStatus.fromWire(statusWire);
    } catch (_) {
      throw BundleFormatException(
        'Edge line $lineNumber has an invalid kind or status.',
      );
    }
    final confidenceRaw = map['confidence'];
    if (confidenceRaw is! num || confidenceRaw < 0 || confidenceRaw > 1) {
      throw BundleFormatException(
        'Edge line $lineNumber has an invalid confidence.',
      );
    }
    final evidenceRaw = map['evidence'];
    Map<String, Object?> evidence = const {};
    if (evidenceRaw is Map) {
      evidence = evidenceRaw.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    } else if (evidenceRaw != null) {
      throw BundleFormatException(
        'Edge line $lineNumber has invalid evidence.',
      );
    }
    final createdAt = _requireDate(map, 'created_at', lineNumber);
    final updatedAt = _requireDate(map, 'updated_at', lineNumber);
    final decidedRaw = map['decided_at'];
    DateTime? decidedAt;
    if (decidedRaw != null) {
      decidedAt = tryParseUtc(decidedRaw);
      if (decidedAt == null) {
        throw BundleFormatException(
          'Edge line $lineNumber has an invalid decided_at.',
        );
      }
    }
    final isDeletedRaw = map['is_deleted'];
    if (isDeletedRaw != null && isDeletedRaw is! bool) {
      throw BundleFormatException(
        'Edge line $lineNumber has an invalid is_deleted flag.',
      );
    }
    return Edge(
      id: id,
      fromThoughtId: from,
      toThoughtId: to,
      kind: kind,
      status: status,
      method: _stringOr(map['method'], 'imported'),
      confidence: confidenceRaw.toDouble(),
      inferenceVersion: _stringOr(
        map['inference_version'],
        defaultInferenceVersion,
      ),
      reason: _stringOr(map['reason'], ''),
      evidence: evidence,
      createdAt: createdAt,
      updatedAt: updatedAt,
      decidedAt: decidedAt,
      isDeleted: isDeletedRaw == true,
    );
  }

  String _requireString(Map<String, Object?> map, String key, int line) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw BundleFormatException(
        'Line $line is missing required string field "$key".',
      );
    }
    return value;
  }

  DateTime _requireDate(Map<String, Object?> map, String key, int line) {
    final parsed = tryParseUtc(map[key]);
    if (parsed == null) {
      throw BundleFormatException(
        'Line $line has an invalid or missing timestamp "$key".',
      );
    }
    return parsed;
  }

  String _stringOr(Object? value, String fallback) =>
      value is String && value.isNotEmpty ? value : fallback;
}
