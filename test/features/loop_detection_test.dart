import 'dart:convert';

import 'package:driftline/app/app.dart';
import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/domain/emotion.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/inference/clustering.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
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

Future<List<Thought>> _captureLoopThoughts(
  DriftlineController controller, {
  String topic = 'deadline pressure loops at work',
  int count = 3,
  RawEmotion emotion = RawEmotion.anxious,
  ThoughtState state = ThoughtState.tension,
}) async {
  final thoughts = <Thought>[];
  for (var i = 0; i < count; i++) {
    final captured = await controller.captureThought(content: topic);
    await controller.overrideState(captured.id, state);
    await controller.overrideEmotion(captured.id, emotion);
    thoughts.add(controller.thoughtById(captured.id)!);
  }
  return thoughts;
}

void main() {
  test(
    'detects 3+ recent Tension or unsettled thoughts in one cluster',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final now = DateTime.utc(2026, 12, 29, 12);
      final clock = FixedClock(now);
      final controller = _createController(db, clock);
      await controller.initialize(autoSeed: false);

      final thoughts = await _captureLoopThoughts(controller);
      final candidates = detectLoopCandidates(controller.allThoughts, now: now);

      expect(candidates, hasLength(1));
      expect(candidates.single.count, 3);
      expect(candidates.single.days, loopDetectionWindowDays);
      expect(candidates.single.thoughtIds.toSet(), {
        for (final thought in thoughts) thought.id,
      });
      expect(
        candidates.single.prompt,
        "You've circled ${candidates.single.label} 3 times in 14 days. "
        'Is there a move you can make in the next 24 hours?',
      );

      // An unsettled emotion alone is enough, even without Tension state.
      final emotionOnly = await _captureLoopThoughts(
        controller,
        topic: 'family money tension returns home',
        state: ThoughtState.spark,
        emotion: RawEmotion.frustrated,
      );
      final withEmotionLoop = detectLoopCandidates(
        controller.allThoughts,
        now: now,
      );
      final emotionIds = {for (final thought in emotionOnly) thought.id};
      expect(
        withEmotionLoop.any(
          (candidate) =>
              candidate.thoughtIds.length == emotionIds.length &&
              candidate.thoughtIds.toSet().containsAll(emotionIds),
        ),
        isTrue,
      );
    },
  );

  test('requires 3 loop thoughts inside the 14-day window', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 29, 12);
    final clock = FixedClock(now);
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);

    // Only two recent thoughts is not enough.
    await _captureLoopThoughts(
      controller,
      topic: 'deadline pressure loops at work',
      count: 2,
    );
    expect(detectLoopCandidates(controller.allThoughts, now: now), isEmpty);

    // A third thought outside the 14-day window does not count.
    clock.set(now.subtract(const Duration(days: 15)));
    await _captureLoopThoughts(
      controller,
      topic: 'deadline pressure loops at work',
      count: 1,
    );
    clock.set(now);
    expect(detectLoopCandidates(controller.allThoughts, now: now), isEmpty);

    // Three recent thoughts, but one settled thought does not count.
    final settledEmotion = RawEmotion.values.firstWhere(
      (emotion) => !unsettledLoopEmotions.contains(emotion),
    );
    final recent = await _captureLoopThoughts(
      controller,
      topic: 'client review tension builds before launch',
      count: 3,
    );
    await controller.overrideState(recent.last.id, ThoughtState.spark);
    await controller.overrideEmotion(recent.last.id, settledEmotion);
    expect(detectLoopCandidates(controller.allThoughts, now: now), isEmpty);
  });

  test('excludes clusters with a Decision member or linked Decision', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 29, 12);
    final clock = FixedClock(now);
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);

    final loop = await _captureLoopThoughts(controller);
    final initial = detectLoopCandidates(controller.allThoughts, now: now);
    expect(initial, hasLength(1));

    // A linked Decision outside the cluster also suppresses the loop.
    expect(
      detectLoopCandidates(
        controller.allThoughts,
        now: now,
        linkedDecisionThoughtIds: {loop.first.id},
      ),
      isEmpty,
    );

    // A Decision that joins the cluster suppresses it too.
    final decision = await controller.captureThought(
      content: 'deadline pressure loops at work',
    );
    await controller.saveBlindReview(decision.id, state: ThoughtState.decision);
    expect(detectLoopCandidates(controller.allThoughts, now: now), isEmpty);
  });

  test('gate, 24-hour move Decision, and one quiet card per session', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 29, 12);
    final clock = FixedClock(now);
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);

    await _captureLoopThoughts(
      controller,
      topic: 'deadline pressure loops at work',
    );
    await _captureLoopThoughts(
      controller,
      topic: 'family money tension returns home',
    );

    // Nudges are opt-in, so no card is claimed yet.
    await controller.refresh();
    expect(controller.loopCard, isNull);
    expect(controller.quietCardSlot.claimedCount, 0);

    await controller.setNudgesOptIn(true);
    final firstCard = controller.loopCard;
    expect(firstCard, isNotNull);
    expect(controller.quietCardSlot.isUsed, isTrue);
    expect(controller.quietCardSlot.claim(), isFalse);

    final decision = await controller.submitLoopNextStep(
      clusterId: firstCard!.clusterId,
      nextStep: 'Email Alex about the deadline before noon.',
    );
    expect(decision.content, 'Email Alex about the deadline before noon.');
    expect(decision.state, ThoughtState.decision);
    expect(decision.reviewStatus, ReviewStatus.reviewed);

    final links = jsonDecode(
      (await controller.thoughts.getSetting(loopDecisionLinksSettingKey))!,
    ) as Map<String, dynamic>;
    expect(links[firstCard.clusterId], decision.id);
    expect(controller.loopCard, isNull);

    // The second eligible cluster must wait for a fresh session because the
    // single quiet-card slot has already been used.
    await controller.refresh();
    expect(controller.loopCard, isNull);
    expect(controller.quietCardSlot.isUsed, isTrue);
  });

  test('set it down persists a 7-day snooze that expires', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 29, 12);
    final clock = FixedClock(now);
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);
    await _captureLoopThoughts(controller);
    await controller.setNudgesOptIn(true);
    final candidate = controller.loopCard!;

    await controller.setLoopDownForNow(candidate.clusterId);
    final snooze = await controller.thoughts.getLoopSnooze(candidate.clusterId);
    expect(snooze, isNotNull);
    expect(snooze!.snoozedUntil, now.add(const Duration(days: 7)));
    expect(controller.loopCard, isNull);
    expect(
      (await controller.thoughts.listLoopSnoozes(
        activeOnly: true,
        now: now,
      )).map((item) => item.clusterKey),
      contains(candidate.clusterId),
    );

    // A fresh session during the snooze window stays quiet.
    final duringSnooze = _createController(db, clock);
    await duringSnooze.initialize(autoSeed: false);
    expect(duringSnooze.loopCard, isNull);

    // Once seven days pass, the snooze expires and the cluster can resurface.
    clock.set(now.add(const Duration(days: 8)));
    final afterSnooze = _createController(db, clock);
    await afterSnooze.initialize(autoSeed: false);
    expect(afterSnooze.loopCard, isNotNull);
    expect(afterSnooze.loopCard!.count, 3);
  });

  testWidgets('quiet card copy, set-down, and inline next step', (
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
    await _captureLoopThoughts(controller);
    await controller.setNudgesOptIn(true);

    await tester.pumpWidget(
      DriftlineApp(controller: controller, autoSeed: false),
    );
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('lens-loop-card'));
    expect(card, findsOneWidget);
    final candidate = controller.loopCard!;
    expect(find.byKey(const ValueKey('loop-card-copy')), findsOneWidget);
    expect(
      find.text(
        "You've circled ${candidate.label} 3 times in 14 days. "
        'Is there a move you can make in the next 24 hours?',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('loop-card-yes')));
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('loop-next-step-input'));
    expect(input, findsOneWidget);
    expect(tester.widget<TextField>(input).maxLines, 1);
    await tester.enterText(input, 'Send the revised draft to Sam.');
    await tester.tap(find.byKey(const ValueKey('loop-next-step-submit')));
    await tester.pumpAndSettle();

    final saved = controller.allThoughts.singleWhere(
      (thought) => thought.content == 'Send the revised draft to Sam.',
    );
    expect(saved.state, ThoughtState.decision);
    expect(saved.reviewStatus, ReviewStatus.reviewed);
    expect(find.byKey(const ValueKey('lens-loop-card')), findsNothing);
  });

  testWidgets('set it down is one tap and clears the card', (tester) async {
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
    await _captureLoopThoughts(controller);
    await controller.setNudgesOptIn(true);

    await tester.pumpWidget(
      DriftlineApp(controller: controller, autoSeed: false),
    );
    await tester.pumpAndSettle();

    final clusterId = controller.loopCard!.clusterId;
    await tester.tap(find.byKey(const ValueKey('loop-card-set-down')));
    await tester.pumpAndSettle();

    expect(controller.loopCard, isNull);
    expect(find.byKey(const ValueKey('lens-loop-card')), findsNothing);
    expect(
      (await controller.thoughts.getLoopSnooze(clusterId))?.snoozedUntil,
      now.add(const Duration(days: 7)),
    );
  });
}
