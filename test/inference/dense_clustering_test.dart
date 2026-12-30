import 'dart:math' as math;

import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/clustering.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _now = DateTime.utc(2026, 12, 29, 12);

Thought _thought(String id, String content, int dayOffset) {
  final created = _now.subtract(Duration(days: dayOffset));
  return Thought(
    id: id,
    content: content,
    contentHash: '0' * 40,
    createdAt: created,
    updatedAt: created,
    isDeleted: false,
    source: ThoughtSource.fixture,
    temperature: null,
    ventMode: VentMode.none,
    state: ThoughtState.spark,
    stateOrigin: StateOrigin.inferred,
    stateConfidence: 0.7,
    inferredTemperature: 3.0,
    inferenceVersion: 'v0-rules-1',
    stateUpdatedAt: null,
  );
}

void main() {
  test('dense threshold constant is 0.50', () {
    expect(denseClusterThreshold, 0.50);
  });

  test('dense clustering joins at 0.50 similarity and splits below it', () {
    final first = _thought('a', 'Ocean walk clears the head.', 2);
    final atThreshold = _thought('b', 'Ocean walk again today.', 1);
    final below = _thought('c', 'Tax forms and spreadsheets.', 0);
    // Cosine(first, atThreshold) = 0.5 exactly; cosine(first, below) = 0.
    final result = clusterThoughts(
      [first, atThreshold, below],
      now: _now,
      embeddings: {
        'a': [1.0, 0.0, 0.0],
        'b': [0.5, math.sqrt(0.75), 0.0],
        'c': [0.0, 0.0, 1.0],
      },
    );
    expect(result.clusters, hasLength(1));
    expect(result.clusters.single.thoughtIds.toSet(), {'a', 'b'});
    expect(result.unclustered.map((t) => t.id), ['c']);
  });

  test('just below the dense threshold stays a solo spark', () {
    final first = _thought('a', 'Ocean walk clears the head.', 2);
    final near = _thought('b', 'Ocean walk again today.', 1);
    // Cosine = 0.49 < 0.50.
    final result = clusterThoughts(
      [first, near],
      now: _now,
      embeddings: {
        'a': [1.0, 0.0],
        'b': [0.49, math.sqrt(1 - 0.49 * 0.49)],
      },
    );
    expect(result.clusters, isEmpty);
    expect(result.unclustered.map((t) => t.id), ['a', 'b']);
  });

  test('single dense thought never forms a cluster', () {
    final only = _thought('solo', 'A lone quiet observation.', 0);
    final result = clusterThoughts(
      [only],
      now: _now,
      embeddings: {
        'solo': [1.0, 0.0],
      },
    );
    expect(result.clusters, isEmpty);
    expect(result.unclustered.map((t) => t.id), ['solo']);
  });

  test('dense labels drop filler and temporal words', () {
    final first = _thought('a', 'Today morning ocean walk clears my head.', 2);
    final second = _thought('b', 'Ocean walk again today.', 1);
    final result = clusterThoughts(
      [first, second],
      now: _now,
      embeddings: {
        'a': [1.0, 0.0],
        'b': [1.0, 0.0],
      },
    );
    expect(result.clusters, hasLength(1));
    final label = result.clusters.single.label.toLowerCase();
    expect(label, contains('ocean'));
    expect(label, contains('walk'));
    expect(label, isNot(contains('today')));
    expect(label, isNot(contains('morning')));
    expect(label, isNot(contains('again')));
  });

  test('manual label override wins over inferred label', () {
    final first = _thought('a', 'Ocean walk clears the head.', 2);
    final second = _thought('b', 'Ocean walk again today.', 1);
    final embeddings = <String, List<double>>{
      'a': [1.0, 0.0],
      'b': [1.0, 0.0],
    };
    final inferred = clusterThoughts(
      [first, second],
      now: _now,
      embeddings: embeddings,
    );
    final clusterId = inferred.clusters.single.id;
    expect(inferred.clusters.single.isManualLabel, isFalse);

    final renamed = clusterThoughts(
      [first, second],
      now: _now,
      embeddings: embeddings,
      labelOverrides: {clusterId: '  Shore loop  '},
    );
    expect(renamed.clusters.single.label, 'Shore loop');
    expect(renamed.clusters.single.isManualLabel, isTrue);
  });
}
