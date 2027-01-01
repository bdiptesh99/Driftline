import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/domain/vent.dart';
import 'package:driftline/features/inspector/inspector_drawer.dart';
import 'package:driftline/features/lens/headspace_view.dart';
import 'package:driftline/features/lens/trajectory_view.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:driftline/inference/edge_rules.dart';
import 'package:driftline/lenses/temperature_lens.dart';
import 'package:driftline/lenses/trajectory_lens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_env.dart';

final DateTime _regressionNow = DateTime.utc(2026, 12, 31, 12);

DriftlineController _controller(AppDatabase db, FixedClock clock) {
  return DriftlineController(
    db: db,
    clock: clock,
    engineLoader: () async =>
        DeterministicEmbeddingsAdapter(fallbackReason: 'test'),
  );
}

Thought _thought({
  required String id,
  required String content,
  required ThoughtState state,
  required DateTime createdAt,
  RawEmotion emotion = RawEmotion.neutral,
}) {
  return Thought(
    id: id,
    content: content,
    contentHash: '0' * 40,
    createdAt: createdAt,
    updatedAt: createdAt,
    isDeleted: false,
    source: ThoughtSource.fixture,
    temperature: null,
    ventMode: VentMode.none,
    state: state,
    stateOrigin: StateOrigin.inferred,
    stateConfidence: 0.7,
    inferredTemperature: 3.0,
    inferenceVersion: 'v0-rules-1',
    stateUpdatedAt: null,
    emotion: emotion,
  );
}

Future<void> _pumpInspector(
  WidgetTester tester,
  DriftlineController controller,
  String thoughtId,
) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(0.8)),
        child: child!,
      ),
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => InspectorDrawer(
            app: controller,
            thoughtId: thoughtId,
            onClose: () {},
            onOpenThought: (_) {},
            onDeleted: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'schema v3 fixture tombstones are excluded and user overrides win',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final controller = _controller(db, FixedClock(_regressionNow));
      await controller.initialize();

      final report = await controller.importBundle(readSchemaV3FixtureJsonl());
      expect(report.insertedThoughts, 19);
      expect(controller.allThoughts, isEmpty);

      final all = await controller.thoughts.listThoughts(includeDeleted: true);
      expect(all, hasLength(19));
      expect(all.every((thought) => thought.isDeleted), isTrue);

      final first = all.firstWhere(
        (thought) => thought.id == '8bbfb6a2-2edc-4e42-a387-3bcf9385ef8e',
      );
      expect(first.emotion, RawEmotion.sad);
      expect(first.emotionOrigin, EmotionOrigin.user);
      expect(first.userEmotion, RawEmotion.sad);
      expect(first.userState, ThoughtState.tension);
      expect(first.reviewStatus, ReviewStatus.reviewed);
      expect(
        all.every((thought) => thought.emotionOrigin == EmotionOrigin.user),
        isTrue,
      );
      expect(
        all.every((thought) => thought.reviewStatus == ReviewStatus.reviewed),
        isTrue,
      );

      expect(controller.gravity!.totalThoughts, 0);
      expect(controller.headspace!.totalThoughts, 0);
      expect(controller.temperature!.totalThoughts, 0);
      expect(controller.trajectory!.totalThoughts, 0);
      expect(controller.headspace!.clusters, isEmpty);
      expect(controller.temperature!.anchors, isEmpty);
      expect(controller.temperature!.fogLoops, isEmpty);
    },
  );

  test('bundle merger tombstone follows newest updated_at', () async {
    final activeOlder = readSchemaV3FixtureJsonl(tombstones: false)
        .replaceAll('"updated_at":"2026-12-31T', '"updated_at":"2026-12-30T');
    final tombstoneNewer = readSchemaV3FixtureJsonl();

    final dbA = openMemoryDatabase();
    addTearDown(dbA.close);
    final controllerA = _controller(dbA, FixedClock(_regressionNow));
    await controllerA.initialize();
    await controllerA.importBundle(activeOlder);
    expect(controllerA.allThoughts, hasLength(19));
    await controllerA.importBundle(tombstoneNewer);
    expect(controllerA.allThoughts, isEmpty);
    final tombstoned = await controllerA.thoughts.listThoughts(
      includeDeleted: true,
    );
    expect(tombstoned.every((thought) => thought.isDeleted), isTrue);

    final dbB = openMemoryDatabase();
    addTearDown(dbB.close);
    final controllerB = _controller(dbB, FixedClock(_regressionNow));
    await controllerB.initialize();
    await controllerB.importBundle(tombstoneNewer);
    await controllerB.importBundle(activeOlder);
    expect(controllerB.allThoughts, isEmpty);
  });

  test(
    'cloned schema v3 fixture clusters related topics and isolates solos',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final controller = _controller(db, FixedClock(_regressionNow));
      await controller.initialize();
      await controller.importBundle(
        readSchemaV3FixtureJsonl(tombstones: false),
      );

      expect(controller.allThoughts, hasLength(19));
      final gravity = controller.gravity!;
      expect(gravity.clusters, hasLength(5));
      expect(gravity.mutedThoughtCount, 2);
      expect(gravity.totalThoughts, 19);

      const soloIds = {
        '4df3fc3f-eeff-4f94-b8cd-d5325b921d1e', // wet slate
        '1e18c727-339a-4468-a21d-5537e1bc4396', // new mug
      };
      for (final cluster in gravity.clusters) {
        expect(cluster.size, greaterThanOrEqualTo(2));
        expect(cluster.thoughtIds.toSet().intersection(soloIds), isEmpty);
      }

      final headspace = controller.headspace!;
      expect(headspace.clusters, hasLength(5));
      expect(headspace.points, hasLength(19));
      final soloPoints = headspace.points
          .where((point) => soloIds.contains(point.thoughtId))
          .toList();
      expect(soloPoints, hasLength(2));
      expect(soloPoints.every((point) => point.clusterId == null), isTrue);
      final firstSolo = soloPoints.first;
      final secondSolo = soloPoints.last;
      expect(
        (firstSolo.x * firstSolo.x + firstSolo.y * firstSolo.y),
        greaterThan(0.25),
      );
      expect(
        (firstSolo.x - secondSolo.x).abs() + (firstSolo.y - secondSolo.y).abs(),
        greaterThan(0.4),
      );
      for (final point in headspace.points) {
        expect(point.x, inInclusiveRange(-1, 1));
        expect(point.y, inInclusiveRange(-1, 1));
        expect(point.z, inInclusiveRange(-1, 1));
      }

      final byId = {
        for (final thought in controller.allThoughts) thought.id: thought,
      };
      final temperature = controller.temperature!;
      expect(temperature.totalThoughts, 19);
      expect(temperature.points, hasLength(19));
      expect(temperature.anchors, isNotEmpty);
      expect(temperature.fogLoops, isNotEmpty);
      for (final anchor in temperature.anchors) {
        expect(anchor.thoughtIds, isNotEmpty);
        expect(anchor.size, anchor.thoughtIds.length);
        expect(anchor.anchorCount, anchor.thoughtIds.length);
        for (final id in anchor.thoughtIds) {
          expect(byId[id]!.state, ThoughtState.anchor);
        }
      }
      for (final loop in temperature.fogLoops) {
        expect(loop.thoughtIds.length, greaterThanOrEqualTo(2));
        expect(loop.size, loop.thoughtIds.length);
        expect(loop.tensionCount, loop.thoughtIds.length);
        for (final id in loop.thoughtIds) {
          expect(byId[id]!.state, ThoughtState.tension);
        }
      }
      expect(controller.trajectory!.totalThoughts, 19);
    },
  );

  test('temperature splits anchor and fog members at the thought level', () {
    final now = DateTime.utc(2026, 12, 31, 12);
    final thoughts = [
      _thought(
        id: 'a1',
        content: 'Shared sleep loop note alpha.',
        state: ThoughtState.anchor,
        emotion: RawEmotion.calm,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      _thought(
        id: 'a2',
        content: 'Shared sleep loop note beta.',
        state: ThoughtState.anchor,
        emotion: RawEmotion.calm,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      _thought(
        id: 't1',
        content: 'Shared sleep loop note gamma.',
        state: ThoughtState.tension,
        emotion: RawEmotion.anxious,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      _thought(
        id: 't2',
        content: 'Shared sleep loop note delta.',
        state: ThoughtState.tension,
        emotion: RawEmotion.anxious,
        createdAt: now,
      ),
    ];
    final lens = buildTemperature(thoughts, const [], now: now);
    expect(lens.anchors, hasLength(1));
    expect(lens.fogLoops, hasLength(1));
    final anchor = lens.anchors.single;
    expect(anchor.thoughtIds.toSet(), {'a1', 'a2'});
    expect(anchor.size, 2);
    expect(anchor.anchorCount, 2);
    expect(anchor.avgTemperature, 4.0);
    final fog = lens.fogLoops.single;
    expect(fog.thoughtIds.toSet(), {'t1', 't2'});
    expect(fog.size, 2);
    expect(fog.tensionCount, 2);
    expect(fog.avgTemperature, 1.0);
    expect(
      fog.thoughtIds.toSet().intersection(anchor.thoughtIds.toSet()),
      isEmpty,
    );
  });

  test('pulls toward requires stronger similarity and topic alignment', () {
    final now = DateTime.utc(2026, 12, 31, 12);
    final earlier = _thought(
      id: 'annie',
      content: 'Annie keeps pulling at my local thoughts; the heavy feeling lingers tonight.',
      state: ThoughtState.tension,
      createdAt: now.subtract(const Duration(days: 2)),
    );
    final decision = _thought(
      id: 'llm',
      content: 'I decided to use local models for work tasks and daily notes.',
      state: ThoughtState.decision,
      createdAt: now,
    );
    final suggestions = generateEdgeSuggestions([
      earlier,
      decision,
    ], config: const InferenceConfig());
    expect(
      suggestions.where(
        (edge) =>
            edge.kind == EdgeKind.pullsToward &&
            edge.fromThoughtId == 'annie' &&
            edge.toThoughtId == 'llm',
      ),
      isEmpty,
    );
  });

  test(
    'saveBlindReview refreshes suggested edges from reviewed states',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final clock = FixedClock(_regressionNow);
      final controller = _controller(db, clock);
      await controller.initialize();

      final earlier = await controller.inference.recordThought(
        'Quiet sleep note one.',
        createdAt: _regressionNow.subtract(const Duration(days: 2)),
      );
      final later = await controller.inference.recordThought(
        'Quiet sleep note two.',
        createdAt: _regressionNow.subtract(const Duration(days: 1)),
      );
      await controller.refresh();
      expect(controller.edgesForThought(earlier.id), isEmpty);

      await controller.saveBlindReview(
        earlier.id,
        emotion: RawEmotion.sad,
        state: ThoughtState.tension,
      );
      await controller.saveBlindReview(
        later.id,
        emotion: RawEmotion.calm,
        state: ThoughtState.anchor,
      );

      final edges = controller.edgesForThought(earlier.id);
      expect(
        edges.any(
          (edge) =>
              edge.kind == EdgeKind.steadies &&
              edge.fromThoughtId == later.id &&
              edge.toThoughtId == earlier.id,
        ),
        isTrue,
      );
    },
  );

  test('headspace label offset anchors and clamps to the canvas', () {
    expect(
      headspaceLabelOffset(
        centroid: const Offset(100, 50),
        labelSize: const Size(40, 12),
        canvasSize: const Size(200, 100),
      ),
      const Offset(80, 44),
    );
    expect(
      headspaceLabelOffset(
        centroid: const Offset(2, 2),
        labelSize: const Size(40, 12),
        canvasSize: const Size(200, 100),
      ),
      const Offset(4, 4),
    );
    expect(
      headspaceLabelOffset(
        centroid: const Offset(198, 98),
        labelSize: const Size(40, 12),
        canvasSize: const Size(200, 100),
      ),
      const Offset(156, 84),
    );
  });

  testWidgets('blind review carries user mood and suggests inferred mood', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(620, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = openMemoryDatabase();
    addTearDown(db.close);
    final controller = _controller(db, FixedClock(_regressionNow));
    await controller.initialize();

    final explicit = await controller.captureThought(
      content: 'An explicit calm capture about a quiet morning.',
      emotion: RawEmotion.calm.wire,
    );
    await _pumpInspector(tester, controller, explicit.id);
    final calmChip = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('inspector-blind-emotion-calm')),
    );
    expect(calmChip.selected, isTrue);
    expect(find.text('Suggested'), findsNothing);
    for (final state in ThoughtState.values) {
      final chip = tester.widget<ChoiceChip>(
        find.byKey(ValueKey('inspector-blind-state-${state.name}')),
      );
      expect(chip.selected, isFalse);
    }

    final auto = await controller.captureThought(
      content: 'An automatic mood capture about a worried deadline.',
    );
    expect(auto.emotionOrigin, EmotionOrigin.inferred);
    final suggested = auto.inferredEmotion ?? auto.emotion;
    await _pumpInspector(tester, controller, auto.id);
    expect(find.text('Suggested'), findsWidgets);
    final suggestedChip = tester.widget<ChoiceChip>(
      find.byKey(ValueKey('inspector-blind-emotion-${suggested.wire}')),
    );
    expect(suggestedChip.selected, isFalse);
    for (final state in ThoughtState.values) {
      final chip = tester.widget<ChoiceChip>(
        find.byKey(ValueKey('inspector-blind-state-${state.name}')),
      );
      expect(chip.selected, isFalse);
    }
    await tester.tap(
      find.byKey(ValueKey('inspector-blind-emotion-${suggested.wire}')),
    );
    await tester.pumpAndSettle();
    final confirmedChip = tester.widget<ChoiceChip>(
      find.byKey(ValueKey('inspector-blind-emotion-${suggested.wire}')),
    );
    expect(confirmedChip.selected, isTrue);
  });

  testWidgets('trajectory labels and semantics match reviewed counts', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final thought = _thought(
      id: 'inferred-decision',
      content: 'An unreviewed inferred decision should stay out of the counts.',
      state: ThoughtState.decision,
      createdAt: _regressionNow.subtract(const Duration(days: 1)),
    );
    final lens = buildTrajectory([thought], const [], now: _regressionNow);
    expect(lens.decisions, hasLength(1));
    expect(thought.reviewStatus, ReviewStatus.unreviewed);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TrajectoryView(
              lens: lens,
              thoughts: [thought],
              onInspect: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 thread'), findsOneWidget);
    expect(find.text('0 active links'), findsOneWidget);
    expect(find.text('0 decisions'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Trajectory timeline with 1 thread, 0 links, and 0 decisions.',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
