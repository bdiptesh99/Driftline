import 'package:driftline/app/app.dart';
import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/inference/clustering.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:driftline/lenses/trajectory_lens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_env.dart';

DriftlineController _createController(AppDatabase db, FixedClock clock) {
  return DriftlineController(
    db: db,
    clock: clock,
    engineLoader: () async =>
        DeterministicEmbeddingsAdapter(fallbackReason: 'test'),
  );
}

Future<Thought> _createReviewedTension(
  DriftlineController controller,
  FixedClock clock, {
  required DateTime at,
  required String content,
}) async {
  clock.set(at);
  final captured = await controller.captureThought(content: content);
  await controller.saveBlindReview(captured.id, state: ThoughtState.tension);
  return controller.thoughtById(captured.id)!;
}

void main() {
  group('lookback eligibility', () {
    test('finds 7+ day old Tension thoughts but not recent ones', () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final now = DateTime.utc(2026, 12, 29, 12);
      final clock = FixedClock(now);
      final controller = _createController(db, clock);
      await controller.initialize(autoSeed: false);

      final oldThought = await _createReviewedTension(
        controller,
        clock,
        at: now.subtract(const Duration(days: 8)),
        content: 'An old tense thought about the review meeting.',
      );
      await _createReviewedTension(
        controller,
        clock,
        at: now.subtract(const Duration(days: 6)),
        content: 'A recent tense thought about weekend plans.',
      );
      clock.set(now);
      await controller.refresh();

      final candidates = detectLookbackCandidates(
        controller.allThoughts,
        now: now,
      );
      expect(candidates, hasLength(1));
      expect(candidates.single.targetId, oldThought.id);
      expect(candidates.single.isCluster, isFalse);
      expect(
        candidates.single.prompt,
        'Last week ${oldThought.preview} felt heavy. How does it look now?',
      );
    });

    test(
      'groups heavy Tension clusters and honors existing check-ins',
      () async {
        final db = openMemoryDatabase();
        addTearDown(db.close);
        final now = DateTime.utc(2026, 12, 29, 12);
        final clock = FixedClock(now);
        final controller = _createController(db, clock);
        await controller.initialize(autoSeed: false);

        final old = <Thought>[];
        for (var i = 0; i < 3; i++) {
          old.add(
            await _createReviewedTension(
              controller,
              clock,
              at: now.subtract(const Duration(days: 20)),
              content: 'deadline pressure loops at work',
            ),
          );
        }
        clock.set(now);
        await controller.refresh();

        final candidates = detectLookbackCandidates(
          controller.allThoughts,
          now: now,
        );
        expect(candidates, hasLength(1));
        expect(candidates.single.isCluster, isTrue);
        expect(candidates.single.thoughtIds.toSet(), {
          for (final thought in old) thought.id,
        });
        expect(candidates.single.label, isNotEmpty);

        final cluster = clusterThoughts(
          controller.allThoughts,
          now: now,
        ).clusters.single;
        expect(
          detectLookbackCandidates(
            controller.allThoughts,
            now: now,
            checkedTargetIds: {cluster.id},
          ),
          isEmpty,
        );
        expect(
          detectLookbackCandidates(
            controller.allThoughts,
            now: now,
            checkedTargetIds: {old.first.id},
          ),
          isEmpty,
        );
      },
    );
  });

  test(
    'shared quiet-card slot gives Loop priority and caps at one per session',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final now = DateTime.utc(2026, 12, 29, 12);
      final clock = FixedClock(now);
      final controller = _createController(db, clock);
      await controller.initialize(autoSeed: false);

      final oldThought = await _createReviewedTension(
        controller,
        clock,
        at: now.subtract(const Duration(days: 8)),
        content: 'Old pressure about the annual review.',
      );
      final loopThoughts = <Thought>[];
      for (var i = 0; i < 3; i++) {
        loopThoughts.add(
          await _createReviewedTension(
            controller,
            clock,
            at: now.subtract(Duration(hours: i + 1)),
            content: 'deadline pressure loops at work',
          ),
        );
      }
      clock.set(now);
      await controller.refresh();
      expect(
        detectLookbackCandidates(
          controller.allThoughts,
          now: now,
        ).map((candidate) => candidate.targetId),
        contains(oldThought.id),
      );

      await controller.setNudgesOptIn(true);
      expect(controller.loopCard, isNotNull);
      expect(controller.loopCard!.thoughtIds.toSet(), {
        for (final thought in loopThoughts) thought.id,
      });
      expect(controller.lookbackCard, isNull);
      expect(controller.quietCardSlot.isUsed, isTrue);

      await controller.setLoopDownForNow(controller.loopCard!.clusterId);
      expect(controller.loopCard, isNull);
      // The lookback target is still eligible, but this session's card slot is
      // already spent.
      expect(controller.lookbackCard, isNull);
      expect(controller.quietCardSlot.isUsed, isTrue);
      await controller.refresh();
      expect(controller.lookbackCard, isNull);

      // A fresh session has a fresh slot; with the loop snoozed, lookback wins.
      final freshSession = _createController(db, clock);
      await freshSession.initialize(autoSeed: false);
      expect(freshSession.loopCard, isNull);
      expect(freshSession.lookbackCard, isNotNull);
      expect(freshSession.lookbackCard!.targetId, oldThought.id);
    },
  );

  test(
    'saves lookback outcomes to SQLite and suppresses future cards',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final now = DateTime.utc(2026, 12, 29, 12);
      final clock = FixedClock(now);
      final controller = _createController(db, clock);
      await controller.initialize(autoSeed: false);
      final oldThought = await _createReviewedTension(
        controller,
        clock,
        at: now.subtract(const Duration(days: 9)),
        content: 'An old tense thought that needs a reality check.',
      );
      clock.set(now);
      await controller.setNudgesOptIn(true);
      final candidate = controller.lookbackCard!;
      expect(candidate.targetId, oldThought.id);

      await controller.recordLookbackOutcome(
        targetId: candidate.targetId,
        outcome: LookbackOutcome.faded,
      );
      expect(controller.lookbackCard, isNull);

      final rows = await controller.thoughts.getLookbackCheckIns(
        targetId: candidate.targetId,
      );
      expect(rows, hasLength(1));
      expect(rows.single.outcome, LookbackOutcome.faded);
      expect(rows.single.checkedAt, now);

      final freshSession = _createController(db, clock);
      await freshSession.initialize(autoSeed: false);
      expect(freshSession.lookbackCard, isNull);
      expect(
        freshSession.checkedLookbackTargetIds,
        contains(candidate.targetId),
      );
    },
  );

  test('Trajectory emits Faded and Resolved marker data only', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 29, 12);
    final clock = FixedClock(now);
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);
    final faded = await _createReviewedTension(
      controller,
      clock,
      at: now.subtract(const Duration(days: 10)),
      content: 'Faded pressure from an old deadline.',
    );
    final resolved = await _createReviewedTension(
      controller,
      clock,
      at: now.subtract(const Duration(days: 11)),
      content: 'Resolved tension from a settled conversation.',
    );
    final stillActive = await _createReviewedTension(
      controller,
      clock,
      at: now.subtract(const Duration(days: 12)),
      content: 'Still active tension about money.',
    );
    clock.set(now);
    await controller.thoughts.saveLookbackCheckIn(
      targetId: faded.id,
      outcome: LookbackOutcome.faded,
      checkedAt: now,
    );
    await controller.thoughts.saveLookbackCheckIn(
      targetId: resolved.id,
      outcome: LookbackOutcome.resolved,
      checkedAt: now,
    );
    await controller.thoughts.saveLookbackCheckIn(
      targetId: stillActive.id,
      outcome: LookbackOutcome.stillActive,
      checkedAt: now,
    );
    await controller.refresh();

    final events = controller.trajectory!.events;
    final fadedEvents = events.where(
      (event) =>
          event.type == lookbackFadedEventType && event.thoughtId == faded.id,
    );
    final resolvedEvents = events.where(
      (event) =>
          event.type == lookbackResolvedEventType &&
          event.thoughtId == resolved.id,
    );
    expect(fadedEvents, hasLength(1));
    expect(resolvedEvents, hasLength(1));
    expect(fadedEvents.single.day, greaterThan(0));
    expect(resolvedEvents.single.day, greaterThan(0));
    expect(events.where((event) => event.thoughtId == stillActive.id), isEmpty);
  });

  testWidgets('lookback card copy, chips, persistence, and Trajectory legend', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = openMemoryDatabase();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 29, 12);
    final clock = FixedClock(now);
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);
    final oldThought = await _createReviewedTension(
      controller,
      clock,
      at: now.subtract(const Duration(days: 8)),
      content: 'Old worry about a presentation.',
    );
    clock.set(now);
    await controller.setNudgesOptIn(true);

    await tester.pumpWidget(
      DriftlineApp(controller: controller, autoSeed: false),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('lens-lookback-card')), findsOneWidget);
    expect(
      find.text(
        'Last week ${oldThought.preview} felt heavy. How does it look now?',
      ),
      findsOneWidget,
    );
    expect(find.text('Faded'), findsOneWidget);
    expect(find.text('Still active'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lookback-faded')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lens-lookback-card')), findsNothing);
    final rows = await controller.thoughts.getLookbackCheckIns(
      targetId: oldThought.id,
    );
    expect(rows, hasLength(1));
    expect(rows.single.outcome, LookbackOutcome.faded);

    await tester.tap(find.byKey(const ValueKey('lens-tab-trajectory')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('trajectory-lookback-legend')),
      findsOneWidget,
    );
  });
}
