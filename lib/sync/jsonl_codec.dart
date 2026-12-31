import 'dart:convert';

import '../core/formatting.dart';
import '../core/ids.dart';
import '../domain/edge.dart';
import '../domain/emotion.dart';
import '../domain/thought.dart';
import '../domain/vent.dart';

const int bundleSchemaVersion = 3;
const int minSupportedBundleSchemaVersion = 1;
const String bundleGenerator = 'driftline-flutter-phase1.5';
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
    this.emotion = RawEmotion.neutral,
    this.emotionOrigin = EmotionOrigin.inferred,
    this.emotionConfidence,
    this.reviewStatus = ReviewStatus.unreviewed,
    this.reviewedAt,
    this.userEmotion,
    this.userState,
    this.parkStatus = ParkStatus.none,
    this.parkedUntil,
    this.carriesReviewMetadata = false,
    this.carriesParkMetadata = false,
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
  final RawEmotion emotion;
  final EmotionOrigin emotionOrigin;
  final double? emotionConfidence;

  /// Schema v3 blind-review state (absent in v1/v2 bundles).
  final ReviewStatus reviewStatus;
  final DateTime? reviewedAt;
  final RawEmotion? userEmotion;
  final ThoughtState? userState;

  /// Schema v3 park lifecycle.
  final ParkStatus parkStatus;
  final DateTime? parkedUntil;

  final bool carriesReviewMetadata;
  final bool carriesParkMetadata;

  bool get isVent => ventMode != VentMode.none;
}

/// Explicit synced user emotion override (`emotion_origin = user_override`).
class BundleEmotionOverride {
  const BundleEmotionOverride({
    required this.thoughtId,
    required this.emotion,
    required this.updatedAt,
  });

  final String thoughtId;
  final RawEmotion emotion;
  final DateTime updatedAt;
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

class BundleClusterLabel {
  const BundleClusterLabel({
    required this.clusterId,
    required this.label,
    required this.updatedAt,
  });

  final String clusterId;
  final String label;
  final DateTime updatedAt;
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
    this.userEmotions = const [],
    this.loopSnoozes = const [],
    this.lookbackCheckIns = const [],
    this.clusterLabels = const [],
  });

  final BundleHeader header;
  final List<BundleThought> thoughts;
  final List<BundlePulse> pulses;
  final List<BundleStateOverride> userStates;
  final List<BundleEmotionOverride> userEmotions;
  final List<Edge> edges;
  final List<LoopSnooze> loopSnoozes;
  final List<LookbackCheckIn> lookbackCheckIns;
  final List<BundleClusterLabel> clusterLabels;
  final List<String> warnings;
  final int? footerThoughtCount;
  final int? footerEdgeCount;
}

/// Encodes and validates the JSONL sync bundle (schema v3, v1/v2-compatible).
///
/// Privacy rules live here:
/// - Released vents never include `content` or `content_hash`.
/// - Legacy sealed hidden text is never a bundle line.
/// - Derived rows (embeddings, lenses, inferred states) are recomputed locally.
class JsonlBundleCodec {
  const JsonlBundleCodec();

  String encode({
    required List<Thought> thoughts,
    required List<Edge> edges,
    required DateTime exportedAt,
    String inferenceVersion = defaultInferenceVersion,
    String generator = bundleGenerator,
    List<LoopSnooze> loopSnoozes = const [],
    List<LookbackCheckIn> lookbackCheckIns = const [],
    Map<String, String> clusterLabels = const {},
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
        'emotion': thought.emotion.wire,
        'emotion_origin': thought.emotionOrigin.wire,
        'emotion_confidence': thought.emotionConfidence,
        'review_status': thought.reviewStatus.wire,
        'reviewed_at': thought.reviewedAt == null
            ? null
            : formatUtcIso(thought.reviewedAt!),
        'user_emotion': thought.userEmotion?.wire,
        'user_state': thought.userState?.wire,
        'park_status': thought.parkStatus.wire,
        'parked_until': thought.parkedUntil == null
            ? null
            : formatUtcIso(thought.parkedUntil!),
      });
      lines.add(jsonEncode(line));

      if (thought.ventMode != VentMode.none && thought.pulse != null) {
        final pulse = thought.pulse!;
        lines.add(
          jsonEncode({
            'type': 'vent_pulse',
            'thought_id': thought.id,
            'pulse_at': formatUtcIso(pulse.pulseAt),
            'emotion': RawEmotion.parse(pulse.emotion).wire,
            'intensity_boost': pulse.intensityBoost,
          }),
        );
      }
      if (thought.emotionOrigin == EmotionOrigin.user) {
        lines.add(
          jsonEncode({
            'type': 'thought_emotion',
            'thought_id': thought.id,
            'emotion': thought.emotion.wire,
            'emotion_origin': EmotionOrigin.user.wire,
            'emotion_confidence': null,
            'updated_at': formatUtcIso(thought.updatedAt),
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

    final orderedSnoozes = [...loopSnoozes]
      ..sort((a, b) {
        final byTime = a.updatedAt.compareTo(b.updatedAt);
        if (byTime != 0) return byTime;
        return a.clusterKey.compareTo(b.clusterKey);
      });
    for (final snooze in orderedSnoozes) {
      lines.add(
        jsonEncode({
          'type': 'loop_snooze',
          'cluster_key': snooze.clusterKey,
          'snoozed_until': formatUtcIso(snooze.snoozedUntil),
          'updated_at': formatUtcIso(snooze.updatedAt),
        }),
      );
    }

    final orderedCheckIns = [...lookbackCheckIns]
      ..sort((a, b) {
        final byTime = a.checkedAt.compareTo(b.checkedAt);
        if (byTime != 0) return byTime;
        return a.id.compareTo(b.id);
      });
    for (final checkIn in orderedCheckIns) {
      lines.add(
        jsonEncode({
          'type': 'lookback_checkin',
          'id': checkIn.id,
          'target_id': checkIn.targetId,
          'outcome': checkIn.outcome.wire,
          'checked_at': formatUtcIso(checkIn.checkedAt),
        }),
      );
    }

    final orderedLabels = clusterLabels.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final entry in orderedLabels) {
      final label = entry.value.trim();
      if (entry.key.trim().isEmpty || label.isEmpty) continue;
      lines.add(
        jsonEncode({
          'type': 'cluster_label',
          'cluster_id': entry.key,
          'label': label,
          'updated_at': formatUtcIso(exportedAt),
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
    final userEmotions = <BundleEmotionOverride>[];
    final edges = <Edge>[];
    final loopSnoozes = <LoopSnooze>[];
    final lookbackCheckIns = <LookbackCheckIn>[];
    final clusterLabels = <BundleClusterLabel>[];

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
        case 'thought_emotion':
          final emotionLine = _decodeEmotionOverride(
            map,
            entry.lineNumber,
            warnings,
          );
          if (emotionLine != null) userEmotions.add(emotionLine);
        case 'edge':
          edges.add(_decodeEdge(map, entry.lineNumber));
        case 'loop_snooze':
          loopSnoozes.add(_decodeLoopSnooze(map, entry.lineNumber));
        case 'lookback_checkin':
          lookbackCheckIns.add(_decodeLookbackCheckIn(map, entry.lineNumber));
        case 'cluster_label':
          clusterLabels.add(_decodeClusterLabel(map, entry.lineNumber));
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

    // Legacy v1 (or hand-authored v2) bundles may only mark the user emotion
    // on the thought line. Surface those as overrides so merges into existing
    // thoughts apply them with the same newer-wins protection as v2 lines.
    final explicitEmotionIds = {
      for (final override in userEmotions) override.thoughtId,
    };
    for (final thought in thoughts) {
      if (thought.emotionOrigin == EmotionOrigin.user &&
          !explicitEmotionIds.contains(thought.id)) {
        explicitEmotionIds.add(thought.id);
        userEmotions.add(
          BundleEmotionOverride(
            thoughtId: thought.id,
            emotion: thought.emotion,
            updatedAt: thought.updatedAt,
          ),
        );
      }
      if (thought.userEmotion != null &&
          !explicitEmotionIds.contains(thought.id)) {
        explicitEmotionIds.add(thought.id);
        userEmotions.add(
          BundleEmotionOverride(
            thoughtId: thought.id,
            emotion: thought.userEmotion!,
            updatedAt: thought.updatedAt,
          ),
        );
      }
    }
    final explicitStateIds = {
      for (final override in userStates) override.thoughtId,
    };
    for (final thought in thoughts) {
      if (thought.userState != null && !explicitStateIds.contains(thought.id)) {
        explicitStateIds.add(thought.id);
        userStates.add(
          BundleStateOverride(
            thoughtId: thought.id,
            state: thought.userState!,
            updatedAt: thought.updatedAt,
            inferenceVersion: header.inferenceVersion,
            inferredTemperature: null,
          ),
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
      userEmotions: userEmotions,
      edges: edges,
      loopSnoozes: loopSnoozes,
      lookbackCheckIns: lookbackCheckIns,
      clusterLabels: clusterLabels,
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
    if (version is! int ||
        version < minSupportedBundleSchemaVersion ||
        version > bundleSchemaVersion) {
      throw BundleFormatException(
        'Unsupported bundle schema_version: $version '
        '(expected $minSupportedBundleSchemaVersion..$bundleSchemaVersion).',
      );
    }
    final exportedAt = tryParseUtc(map['exported_at']);
    if (exportedAt == null) {
      throw const BundleFormatException(
        'bundle_header has an invalid exported_at timestamp.',
      );
    }
    return BundleHeader(
      schemaVersion: version,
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
    const validVentModes = {'none', 'vent', 'burn', 'seal'};
    if (!validVentModes.contains(ventWire)) {
      throw BundleFormatException(
        'Line $lineNumber has an invalid vent_mode "$ventWire".',
      );
    }
    final ventMode = VentMode.fromWire(ventWire);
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

    // Schema v2 carries explicit emotion fields. Schema v1 (and any line
    // without `emotion`) maps legacy temperature 1..5 to the unified emotion
    // vocabulary, treating a numeric rating as a user override.
    final RawEmotion emotion;
    final EmotionOrigin emotionOrigin;
    double? emotionConfidence;
    if (map.containsKey('emotion') && map['emotion'] != null) {
      final emotionRaw = map['emotion'];
      final parsed = emotionRaw is String
          ? RawEmotion.tryParse(emotionRaw)
          : null;
      if (parsed == null) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid emotion "$emotionRaw".',
        );
      }
      emotion = parsed;
      final originRaw = map['emotion_origin'];
      if (originRaw == null) {
        emotionOrigin = EmotionOrigin.inferred;
      } else if (originRaw == 'inferred') {
        emotionOrigin = EmotionOrigin.inferred;
      } else if (originRaw == 'user_override' || originRaw == 'user') {
        emotionOrigin = EmotionOrigin.user;
      } else {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid emotion_origin "$originRaw".',
        );
      }
      final confidenceRaw = map['emotion_confidence'];
      if (confidenceRaw != null) {
        if (confidenceRaw is! num || confidenceRaw < 0 || confidenceRaw > 1) {
          throw BundleFormatException(
            'Thought line $lineNumber has an invalid emotion_confidence.',
          );
        }
        emotionConfidence = confidenceRaw.toDouble();
      }
    } else {
      emotion = legacyTemperatureToEmotion(temperature);
      emotionOrigin = temperature != null
          ? EmotionOrigin.user
          : EmotionOrigin.inferred;
    }

    final carriesReviewMetadata =
        map.containsKey('review_status') ||
        map.containsKey('reviewed_at') ||
        map.containsKey('user_emotion') ||
        map.containsKey('user_state');
    final carriesParkMetadata =
        map.containsKey('park_status') || map.containsKey('parked_until');

    var reviewStatus = ReviewStatus.unreviewed;
    if (map.containsKey('review_status')) {
      final rawStatus = map['review_status'];
      if (rawStatus == ReviewStatus.unreviewed.wire) {
        reviewStatus = ReviewStatus.unreviewed;
      } else if (rawStatus == ReviewStatus.reviewed.wire) {
        reviewStatus = ReviewStatus.reviewed;
      } else {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid review_status "$rawStatus".',
        );
      }
    }
    DateTime? reviewedAt;
    if (map['reviewed_at'] != null) {
      reviewedAt = tryParseUtc(map['reviewed_at']);
      if (reviewedAt == null) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid reviewed_at.',
        );
      }
    }
    RawEmotion? userEmotion;
    if (map['user_emotion'] != null) {
      final raw = map['user_emotion'];
      userEmotion = raw is String ? RawEmotion.tryParse(raw) : null;
      if (userEmotion == null) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid user_emotion "$raw".',
        );
      }
    }
    ThoughtState? userState;
    if (map['user_state'] != null) {
      final raw = map['user_state'];
      userState = raw is String ? ThoughtState.tryParse(raw) : null;
      if (userState == null) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid user_state "$raw".',
        );
      }
    }

    var parkStatus = ParkStatus.none;
    if (map.containsKey('park_status')) {
      final rawPark = map['park_status'];
      if (rawPark is! String ||
          !ParkStatus.values.any((status) => status.wire == rawPark)) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid park_status "$rawPark".',
        );
      }
      parkStatus = ParkStatus.fromWire(rawPark);
    }
    DateTime? parkedUntil;
    if (map['parked_until'] != null) {
      parkedUntil = tryParseUtc(map['parked_until']);
      if (parkedUntil == null) {
        throw BundleFormatException(
          'Thought line $lineNumber has an invalid parked_until.',
        );
      }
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
      emotion: emotion,
      emotionOrigin: emotionOrigin,
      emotionConfidence: emotionOrigin == EmotionOrigin.user
          ? null
          : emotionConfidence,
      reviewStatus: reviewStatus,
      reviewedAt: reviewedAt,
      userEmotion: userEmotion,
      userState: userState,
      parkStatus: parkStatus,
      parkedUntil: parkedUntil,
      carriesReviewMetadata: carriesReviewMetadata,
      carriesParkMetadata: carriesParkMetadata,
    );
  }

  BundlePulse _decodePulse(Map<String, Object?> map, int lineNumber) {
    final thoughtId = _requireString(map, 'thought_id', lineNumber);
    final pulseAt = _requireDate(map, 'pulse_at', lineNumber);
    final emotionRaw = _requireString(map, 'emotion', lineNumber);
    final emotion = RawEmotion.tryParse(emotionRaw);
    if (emotion == null) {
      throw BundleFormatException(
        'vent_pulse line $lineNumber has an invalid emotion "$emotionRaw".',
      );
    }
    final boostRaw = map['intensity_boost'];
    if (boostRaw is! num || boostRaw < 0 || boostRaw > 1) {
      throw BundleFormatException(
        'vent_pulse line $lineNumber has an invalid intensity_boost.',
      );
    }
    return BundlePulse(
      thoughtId: thoughtId,
      pulseAt: pulseAt,
      emotion: emotion.wire,
      intensityBoost: boostRaw.toDouble(),
    );
  }

  BundleEmotionOverride? _decodeEmotionOverride(
    Map<String, Object?> map,
    int lineNumber,
    List<String> warnings,
  ) {
    final thoughtId = _requireString(map, 'thought_id', lineNumber);
    final origin = _stringOr(
      map['emotion_origin'],
      EmotionOrigin.inferred.wire,
    );
    if (origin != EmotionOrigin.user.wire && origin != 'user') {
      warnings.add(
        'Ignored inferred thought_emotion at line $lineNumber '
        '(only user overrides are imported).',
      );
      return null;
    }
    final emotionRaw = _requireString(map, 'emotion', lineNumber);
    final emotion = RawEmotion.tryParse(emotionRaw);
    if (emotion == null) {
      throw BundleFormatException(
        'thought_emotion line $lineNumber has an invalid emotion "$emotionRaw".',
      );
    }
    final updatedAt = _requireDate(map, 'updated_at', lineNumber);
    return BundleEmotionOverride(
      thoughtId: thoughtId,
      emotion: emotion,
      updatedAt: updatedAt,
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

  LoopSnooze _decodeLoopSnooze(Map<String, Object?> map, int lineNumber) {
    final clusterKey = _requireString(map, 'cluster_key', lineNumber);
    final snoozedUntil = _requireDate(map, 'snoozed_until', lineNumber);
    final updatedAt = _requireDate(map, 'updated_at', lineNumber);
    return LoopSnooze(
      clusterKey: clusterKey,
      snoozedUntil: snoozedUntil,
      updatedAt: updatedAt,
    );
  }

  LookbackCheckIn _decodeLookbackCheckIn(
    Map<String, Object?> map,
    int lineNumber,
  ) {
    final id = _requireString(map, 'id', lineNumber);
    final targetId = _requireString(map, 'target_id', lineNumber);
    final outcomeWire = _requireString(map, 'outcome', lineNumber);
    LookbackOutcome outcome;
    try {
      outcome = LookbackOutcome.fromWire(outcomeWire);
    } catch (_) {
      throw BundleFormatException(
        'lookback_checkin line $lineNumber has an invalid outcome '
        '"$outcomeWire".',
      );
    }
    final checkedAt = _requireDate(map, 'checked_at', lineNumber);
    return LookbackCheckIn(
      id: id,
      targetId: targetId,
      outcome: outcome,
      checkedAt: checkedAt,
    );
  }

  BundleClusterLabel _decodeClusterLabel(
    Map<String, Object?> map,
    int lineNumber,
  ) {
    final clusterId = _requireString(map, 'cluster_id', lineNumber);
    final label = _requireString(map, 'label', lineNumber);
    final updatedAt = _requireDate(map, 'updated_at', lineNumber);
    return BundleClusterLabel(
      clusterId: clusterId,
      label: label,
      updatedAt: updatedAt,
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
