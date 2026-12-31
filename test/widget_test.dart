import 'dart:io';

import 'package:driftline/app/app.dart';
import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/app/theme.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/test_env.dart';

Future<DriftlineController> pumpDriftline(
  WidgetTester tester, {
  bool seedFixture = false,
  Size size = const Size(1280, 920),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = DriftlineController(
    db: openMemoryDatabase(),
    clock: FixedClock(fixedNow),
    engineLoader: () async =>
        DeterministicEmbeddingsAdapter(fallbackReason: 'test'),
  );
  addTearDown(controller.db.close);
  if (seedFixture) {
    await controller.fixtureLoader.seedFromJson(
      readFixtureJson(),
      now: fixedNow,
    );
  }
  await tester.pumpWidget(
    DriftlineApp(controller: controller, autoSeed: false),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('captures a thought from the open-canvas input with mood', (
    tester,
  ) async {
    final controller = await pumpDriftline(tester);
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('Lens'), findsOneWidget);
    expect(find.byKey(const ValueKey('temperature-4')), findsNothing);
    expect(find.text('Mood: Auto'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('capture-mood')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mood-tray')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mood-calm')));
    await tester.pumpAndSettle();
    expect(find.text('Mood: Calm'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('capture-input')),
      '  A quiet synthetic morning thought.  ',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('capture-submit')));
    await tester.tap(find.byKey(const ValueKey('capture-submit')));
    await tester.pumpAndSettle();

    expect(controller.allThoughts, hasLength(1));
    final thought = controller.allThoughts.single;
    expect(thought.content, 'A quiet synthetic morning thought.');
    expect(thought.temperature, isNull);
    expect(thought.emotion, RawEmotion.calm);
    expect(thought.emotionOrigin, EmotionOrigin.user);
    expect(thought.ventMode, VentMode.none);
    expect(thought.state, isA<ThoughtState>());
    expect(find.byKey(const ValueKey('capture-confirmation')), findsOneWidget);
    expect(find.text('Kept in your vault.'), findsOneWidget);

    // Input resets after submit.
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('capture-input')),
    );
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('capture info sheet opens with privacy copy and dismisses', (
    tester,
  ) async {
    await pumpDriftline(tester);
    await tester.tap(find.byKey(const ValueKey('capture-info')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('capture-info-sheet')), findsOneWidget);
    expect(find.text('Local-only'), findsOneWidget);
    expect(find.text('Vent'), findsWidgets);
    expect(find.text('Park'), findsWidgets);
    expect(find.text('Blind-Until-Reviewed'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('capture-info-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('capture-info-sheet')), findsNothing);
  });

  testWidgets('capture review link and lens review pill open blind review', (
    tester,
  ) async {
    await pumpDriftline(tester);
    await tester.enterText(
      find.byKey(const ValueKey('capture-input')),
      'A synthetic thought waiting for review.',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('capture-submit')));
    await tester.tap(find.byKey(const ValueKey('capture-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('capture-review-now')), findsOneWidget);
    expect(find.byKey(const ValueKey('lens-review-pill')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('capture-review-now')));
    await tester.pumpAndSettle();
    expect(find.text('QUIET INSPECTOR'), findsOneWidget);
  });

  testWidgets('vent tint, release toast, private pulse, and reset', (
    tester,
  ) async {
    final controller = await pumpDriftline(tester);
    final initialChip = tester.widget<FilterChip>(
      find.byKey(const ValueKey('capture-vent')),
    );
    expect(initialChip.selected, isFalse);
    expect(find.byKey(const ValueKey('capture-vent-note')), findsNothing);
    expect(find.text('Drop'), findsOneWidget);
    expect(find.textContaining('↑'), findsNothing);
    expect(find.textContaining('Saved only on this device.'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('capture-vent')));
    await tester.pumpAndSettle();
    final activeChip = tester.widget<FilterChip>(
      find.byKey(const ValueKey('capture-vent')),
    );
    expect(activeChip.selected, isTrue);
    expect(find.byKey(const ValueKey('capture-vent-note')), findsOneWidget);
    expect(find.text('Release'), findsOneWidget);
    final surface = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('capture-surface')),
    );
    final decoration = surface.decoration! as BoxDecoration;
    expect(
      decoration.border!.top.color,
      DriftColors.warm.withValues(alpha: 0.55),
    );

    const ventSecret = 'I feel so anxious and worried tonight zephyr';
    await tester.enterText(
      find.byKey(const ValueKey('capture-input')),
      ventSecret,
    );
    final submit = find.byKey(const ValueKey('capture-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(controller.allThoughts, hasLength(1));
    final released = controller.allThoughts.single;
    expect(released.ventMode, VentMode.vent);
    expect(released.content, isNull);
    expect(released.contentHash, isNull);
    expect(released.pulse, isNotNull);
    expect(released.pulse!.emotion, 'anxious');
    expect(released.emotion, RawEmotion.anxious);
    expect(released.emotionOrigin, EmotionOrigin.inferred);
    expect(await dumpDatabase(controller.db), isNot(contains('zephyr')));
    expect(find.text('Released · Logged as Anxious'), findsOneWidget);
    final fade = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const ValueKey('capture-input')),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(fade.opacity, 0.22);
    final resetChip = tester.widget<FilterChip>(
      find.byKey(const ValueKey('capture-vent')),
    );
    expect(resetChip.selected, isFalse);
  });

  testWidgets('lenses render, headspace orbits, and inspector edits quietly', (
    tester,
  ) async {
    final controller = await pumpDriftline(tester, seedFixture: true);
    final gravity = controller.gravity!;
    expect(gravity.clusters, isNotEmpty);

    // Pick a thought that has at least one edge and sits in a cluster.
    bool inAnyCluster(String id) =>
        gravity.clusters.any((cluster) => cluster.thoughtIds.contains(id));
    String? targetId;
    for (final edge in controller.allEdges) {
      if (inAnyCluster(edge.fromThoughtId)) {
        targetId = edge.fromThoughtId;
        break;
      }
      if (inAnyCluster(edge.toThoughtId)) {
        targetId = edge.toThoughtId;
        break;
      }
    }
    targetId ??= gravity.clusters.first.thoughtIds.first;
    final targetCluster = gravity.clusters.firstWhere(
      (cluster) => cluster.thoughtIds.contains(targetId),
    );

    final clusterChip = find.byKey(
      ValueKey('gravity-cluster-${targetCluster.id}'),
    );
    await tester.ensureVisible(clusterChip);
    await tester.tap(clusterChip);
    await tester.pumpAndSettle();
    final thoughtLink = find.byKey(ValueKey('thought-link-$targetId'));
    expect(thoughtLink, findsOneWidget);
    await tester.ensureVisible(thoughtLink);
    await tester.tap(thoughtLink);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('inspector-content')), findsOneWidget);

    // Fixture thoughts start unreviewed; complete the blind review first so
    // the full inspector (suggested edges, state/emotion chips) is available.
    final initial = await controller.thoughts.getThought(targetId);
    if (initial.reviewStatus == ReviewStatus.unreviewed) {
      await tester.tap(
        find.byKey(ValueKey('inspector-blind-emotion-${initial.emotion.wire}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('inspector-blind-state-${initial.state.name}')),
      );
      await tester.pumpAndSettle();
      final saveReview = find.byKey(
        const ValueKey('inspector-save-blind-review'),
      );
      await tester.ensureVisible(saveReview);
      await tester.tap(saveReview);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'after save review');
    }

    final before = await controller.thoughts.getThought(targetId);
    final targetEdges = controller.edgesForThought(targetId);
    Edge? suggested;
    for (final edge in targetEdges) {
      if (edge.isSuggested) {
        suggested = edge;
        break;
      }
    }
    if (suggested != null) {
      final dismiss = find.byKey(ValueKey('dismiss-edge-${suggested.id}'));
      await tester.ensureVisible(dismiss);
      await tester.tap(dismiss);
      await tester.pumpAndSettle();
      final decided = await controller.edges.getEdge(suggested.id);
      expect(decided.status.name, 'rejected');
      expect(
        controller.trajectory!.edges.map((edge) => edge.id),
        isNot(contains(suggested.id)),
      );
      expect(
        controller.headspace!.bridges.map((edge) => edge.edgeId),
        isNot(contains(suggested.id)),
      );
    }

    final desired = ThoughtState.values.firstWhere(
      (state) => state != before.state,
    );
    final stateChip = find.byKey(ValueKey('inspector-state-${desired.name}'));
    await tester.ensureVisible(stateChip);
    await tester.tap(stateChip);
    await tester.pumpAndSettle();
    final after = await controller.thoughts.getThought(targetId);
    expect(after.state, desired);
    expect(after.stateOrigin, StateOrigin.user);

    final desiredEmotion = after.emotion == RawEmotion.calm
        ? RawEmotion.anxious
        : RawEmotion.calm;
    final emotionChip = find.byKey(
      ValueKey('inspector-emotion-${desiredEmotion.wire}'),
    );
    await tester.ensureVisible(emotionChip);
    await tester.pumpAndSettle();
    await tester.tap(emotionChip);
    await tester.pumpAndSettle();
    final afterEmotion = await controller.thoughts.getThought(targetId);
    expect(afterEmotion.emotion, desiredEmotion);
    expect(afterEmotion.emotionOrigin, EmotionOrigin.user);

    await tester.tap(find.byKey(const ValueKey('inspector-close')));
    await tester.pumpAndSettle();

    for (final name in ['trajectory', 'temperature', 'headspace']) {
      final tab = find.byKey(ValueKey('lens-tab-$name'));
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const ValueKey('headspace-canvas')), findsOneWidget);
    final canvas = find.byKey(const ValueKey('headspace-canvas'));
    await tester.ensureVisible(canvas);
    await tester.drag(canvas, const Offset(60, 24));
    await tester.pumpAndSettle();
    final firstHeadspaceCluster = controller.headspace!.clusters.first;
    await tester.tap(
      find.byKey(ValueKey('headspace-focus-${firstHeadspaceCluster.id}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('headspace-focus-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('headspace-reset')));
    await tester.pumpAndSettle();
  });

  testWidgets('settings opt into nudges, export bundle, and merge import', (
    tester,
  ) async {
    final controller = await pumpDriftline(tester, seedFixture: true);
    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    expect(find.text('Settings & sync'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-engine-info')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('settings-engine-label')))
          .data,
      'Engine: ${controller.inference.engineLabel}',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('settings-model-label')))
          .data,
      'Model: ${controller.inference.modelName}',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('settings-version-label')))
          .data,
      'Embedding version: ${controller.inference.embeddingVersion}',
    );
    if (controller.inference.fallbackReason != null) {
      expect(
        find.byKey(const ValueKey('settings-fallback-reason')),
        findsOneWidget,
      );
    }

    await tester.tap(find.byKey(const ValueKey('nudges-switch')));
    await tester.pumpAndSettle();
    expect(controller.nudgesOptIn, isTrue);
    expect(controller.nudgeMessage, isNotNull);

    await tester.tap(find.byKey(const ValueKey('export-button')));
    await tester.pumpAndSettle();
    final exportOutput = find.byKey(const ValueKey('export-output'));
    expect(exportOutput, findsOneWidget);
    final exported = tester.widget<SelectableText>(exportOutput).data ?? '';
    expect(exported, contains('bundle_header'));
    expect(exported, contains('bundle_footer'));
    expect(exported, contains('"type":"edge"'));

    final sample = File('assets/fixtures/phase1_bundle_sample.jsonl')
        .readAsStringSync();
    final importField = find.byKey(const ValueKey('import-field'));
    await tester.ensureVisible(importField);
    await tester.enterText(importField, sample);
    final importButton = find.byKey(const ValueKey('import-button'));
    await tester.ensureVisible(importButton);
    await tester.tap(importButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings-status')), findsOneWidget);
    expect(find.textContaining('Merged:'), findsOneWidget);
    expect(controller.allThoughts, hasLength(22));
    expect(controller.allEdges, hasLength(13));

    await tester.tap(find.byKey(const ValueKey('settings-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nudge-note')), findsOneWidget);
  });

  testWidgets('narrow layout stacks both sections without overflow', (
    tester,
  ) async {
    final controller = await pumpDriftline(
      tester,
      seedFixture: true,
      size: const Size(390, 844),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('Lens'), findsOneWidget);
    for (final name in ['trajectory', 'temperature', 'headspace', 'gravity']) {
      final tab = find.byKey(ValueKey('lens-tab-$name'));
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(controller.allThoughts, hasLength(19));
  });
}
