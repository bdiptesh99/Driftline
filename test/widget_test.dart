import 'dart:io';

import 'package:driftline/app/app.dart';
import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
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
  testWidgets('captures a thought from the zero-friction input', (
    tester,
  ) async {
    final controller = await pumpDriftline(tester);
    expect(find.text('Capture'), findsOneWidget);
    expect(find.text('Lens'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('capture-input')),
      '  A quiet synthetic morning thought.  ',
    );
    await tester.tap(find.byKey(const ValueKey('temperature-4')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('capture-submit')));
    await tester.pumpAndSettle();

    expect(controller.allThoughts, hasLength(1));
    final thought = controller.allThoughts.single;
    expect(thought.content, 'A quiet synthetic morning thought.');
    expect(thought.temperature, 4);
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

  testWidgets(
    'vent is off by default; burn stores no literal text, seal hides',
    (tester) async {
      final controller = await pumpDriftline(tester);
      final initialSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('vent-switch')),
      );
      expect(initialSwitch.value, isFalse);
      expect(find.textContaining('Burn keeps only a pulse'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('vent-switch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Burn keeps only a pulse'), findsOneWidget);

      const burnSecret = 'burned synthetic zephyr secret';
      await tester.enterText(
        find.byKey(const ValueKey('capture-input')),
        burnSecret,
      );
      final submitAfterBurn = find.byKey(const ValueKey('capture-submit'));
      await tester.ensureVisible(submitAfterBurn);
      await tester.pumpAndSettle();
      await tester.tap(submitAfterBurn);
      await tester.pumpAndSettle();

      expect(controller.allThoughts, hasLength(1));
      final burned = controller.allThoughts.single;
      expect(burned.ventMode, VentMode.burn);
      expect(burned.content, isNull);
      expect(burned.contentHash, isNull);
      expect(burned.pulse, isNotNull);
      expect(await dumpDatabase(controller.db), isNot(contains('zephyr')));
      expect(find.textContaining('Burned to a pulse'), findsOneWidget);
      final resetSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('vent-switch')),
      );
      expect(resetSwitch.value, isFalse);

      final ventSwitch = find.byKey(const ValueKey('vent-switch'));
      await tester.ensureVisible(ventSwitch);
      await tester.pumpAndSettle();
      await tester.tap(ventSwitch);
      await tester.pumpAndSettle();
      final sealSegment = find.text('Seal');
      await tester.ensureVisible(sealSegment);
      await tester.pumpAndSettle();
      await tester.tap(sealSegment);
      await tester.pumpAndSettle();
      const sealSecret = 'sealed synthetic quartz secret';
      await tester.enterText(
        find.byKey(const ValueKey('capture-input')),
        sealSecret,
      );
      final submitAfterSeal = find.byKey(const ValueKey('capture-submit'));
      await tester.ensureVisible(submitAfterSeal);
      await tester.pumpAndSettle();
      await tester.tap(submitAfterSeal);
      await tester.pumpAndSettle();

      expect(controller.allThoughts, hasLength(2));
      final sealed = controller.allThoughts.firstWhere(
        (thought) => thought.ventMode == VentMode.seal,
      );
      expect(sealed.content, isNull);
      expect(sealed.displayContent, contains('Sealed vent'));
      final rawRows = await controller.db
          .customSelect('SELECT content FROM thoughts')
          .get();
      for (final row in rawRows) {
        expect(row.data['content'], isNull);
      }
      expect(await dumpDatabase(controller.db), contains('quartz'));
    },
  );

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

    await tester.tap(find.byKey(const ValueKey('inspector-close')));
    await tester.pumpAndSettle();

    for (final name in ['trajectory', 'temperature', 'headspace']) {
      final tab = find.byKey(ValueKey('lens-tab-$name'));
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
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
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings opt into nudges, export bundle, and merge import', (
    tester,
  ) async {
    final controller = await pumpDriftline(tester, seedFixture: true);
    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    expect(find.text('Settings & sync'), findsOneWidget);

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
