import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../domain/thought.dart';
import '../../inference/inference_service.dart';
import 'edge_repository.dart';
import 'thought_repository.dart';

const String phase1FixtureAsset = 'assets/fixtures/phase1_demo.json';

class FixtureSeedResult {
  const FixtureSeedResult({
    required this.seeded,
    required this.thoughtCount,
    required this.edgeCount,
  });

  final bool seeded;
  final int thoughtCount;
  final int edgeCount;
}

/// Seeds the synthetic Phase 1 demo fixture when the local vault is empty.
class FixtureLoader {
  FixtureLoader({
    required this.inference,
    required this.thoughts,
    required this.edges,
  });

  final InferenceService inference;
  final ThoughtRepository thoughts;
  final EdgeRepository edges;

  Future<FixtureSeedResult> seedIfEmptyFromAsset({
    required DateTime now,
    String assetPath = phase1FixtureAsset,
  }) async {
    if (await thoughts.countActiveThoughts() > 0) {
      return FixtureSeedResult(
        seeded: false,
        thoughtCount: await thoughts.countActiveThoughts(),
        edgeCount: (await edges.listEdges()).length,
      );
    }
    final raw = await rootBundle.loadString(assetPath);
    return seedFromJson(raw, now: now);
  }

  Future<FixtureSeedResult> seedFromJson(
    String raw, {
    required DateTime now,
    ThoughtSource source = ThoughtSource.fixture,
  }) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> || decoded['thoughts'] is! List) {
      throw const FormatException(
        'Fixture must be a JSON object with a "thoughts" list.',
      );
    }
    final items = (decoded['thoughts'] as List).cast<Map<String, dynamic>>();
    final then = now.toUtc();
    for (final item in items) {
      final daysAgo = (item['days_ago'] as num).toDouble();
      final createdAt = then.subtract(
        Duration(microseconds: (daysAgo * Duration.microsecondsPerDay).round()),
      );
      final temperature = (item['temperature'] as num?)?.toInt();
      final emotion = item['emotion'] as String?;
      await inference.recordThought(
        item['content'] as String,
        temperature: temperature,
        emotion: emotion,
        createdAt: createdAt,
        source: source,
      );
    }
    final result = await inference.runInference(now: then);
    return FixtureSeedResult(
      seeded: true,
      thoughtCount: result.thoughtCount,
      edgeCount: (await edges.listEdges()).length,
    );
  }
}
