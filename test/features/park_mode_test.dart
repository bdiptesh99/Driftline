import 'package:driftline/app/app.dart';
import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/domain/park_schedule.dart';
import 'package:driftline/domain/thought.dart';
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

void main() {
  group('park schedule', () {
    test('defaults to 18:30 and parses 24-hour local time', () {
      expect(parseUnpackWindow(null), (hour: 18, minute: 30));
      expect(parseUnpackWindow('07:15'), (hour: 7, minute: 15));
      expect(tryParseUnpackWindow('7:15'), (hour: 7, minute: 15));
      expect(tryParseUnpackWindow('24:00'), isNull);
      expect(tryParseUnpackWindow('18:60'), isNull);
      expect(tryParseUnpackWindow('evening'), isNull);
      expect(formatUnpackWindow(7, 5), '07:05');
    });

    test('computes the next strictly upcoming local occurrence', () {
      final morning = DateTime(2026, 12, 29, 9, 15);
      expect(
        nextUnpackOccurrence(morning, hour: 18, minute: 30),
        DateTime(2026, 12, 29, 18, 30).toUtc(),
      );

      final exact = DateTime(2026, 12, 29, 18, 30);
      expect(
        nextUnpackOccurrence(exact, hour: 18, minute: 30),
        DateTime(2026, 12, 30, 18, 30).toUtc(),
      );

      final evening = DateTime(2026, 12, 29, 18, 31);
      expect(
        nextUnpackOccurrence(evening, hour: 18, minute: 30),
        DateTime(2026, 12, 30, 18, 30).toUtc(),
      );
    });
  });

  test(
    'daily unpack window preference defaults and persists locally',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final clock = FixedClock(fixedNow);
      final controller = _createController(db, clock);
      await controller.initialize(autoSeed: false);

      expect(controller.unpackHour, 18);
      expect(controller.unpackMinute, 30);
      expect(controller.unpackWindowLabel, '18:30');

      await controller.setDailyUnpackWindow(hour: 7, minute: 5);
      expect(controller.unpackWindowLabel, '07:05');
      expect(
        await controller.thoughts.getSetting(dailyUnpackWindowSettingKey),
        '07:05',
      );

      final reloaded = _createController(db, clock);
      await reloaded.initialize(autoSeed: false);
      expect(reloaded.unpackWindowLabel, '07:05');

      await expectLater(
        controller.setDailyUnpackWindow(hour: 25, minute: 0),
        throwsA(isA<ArgumentError>()),
      );
    },
  );

  test(
    'parked capture sets deadline, hides from lenses, and becomes due',
    () async {
      final db = openMemoryDatabase();
      addTearDown(db.close);
      final clock = FixedClock(DateTime.utc(2026, 12, 29, 12));
      final controller = _createController(db, clock);
      await controller.initialize(autoSeed: false);

      final active = await controller.captureThought(
        content: 'A quiet morning walk by the river feels calm.',
      );
      final parked = await controller.captureThought(
        content: 'A parked thought about a foggy morning loop.',
        park: true,
      );

      expect(parked.parkStatus, ParkStatus.parked);
      expect(
        parked.parkedUntil,
        nextUnpackOccurrence(
          clock.now(),
          hour: controller.unpackHour,
          minute: controller.unpackMinute,
        ),
      );
      expect(controller.parkedThoughts.map((t) => t.id), [parked.id]);

      expect(controller.gravity!.totalThoughts, 1);
      expect({
        ...controller.gravity!.clusters.expand((c) => c.thoughtIds),
        ...controller.gravity!.mutedThoughtIds,
      }, isNot(contains(parked.id)));
      expect(controller.trajectory!.totalThoughts, 1);
      expect(
        controller.trajectory!.threads
            .expand((t) => t.points)
            .map((point) => point.thoughtId),
        isNot(contains(parked.id)),
      );
      expect(controller.temperature!.points.map((p) => p.thoughtId), [
        active.id,
      ]);
      expect(controller.headspace!.points.map((p) => p.thoughtId), [active.id]);

      clock.set(parked.parkedUntil!);
      expect(controller.dueParkedThoughts.map((t) => t.id), [parked.id]);
    },
  );

  test('triage actions archive faded and promote still-matters', () async {
    final db = openMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedClock(DateTime.utc(2026, 12, 29, 12));
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);

    final faded = await controller.captureThought(
      content: 'Parked thought one about a foggy morning walk.',
      park: true,
    );
    final promoted = await controller.captureThought(
      content: 'Parked thought two about a foggy morning walk.',
      park: true,
    );

    await controller.markThoughtFaded(faded.id);
    final archived = await controller.thoughts.getThought(faded.id);
    expect(archived.parkStatus, ParkStatus.archivedFaded);
    expect(archived.parkedUntil, isNull);
    expect(archived.content, 'Parked thought one about a foggy morning walk.');
    expect(controller.parkedThoughts.map((t) => t.id), [promoted.id]);

    await controller.promoteParkedThought(promoted.id);
    final kept = await controller.thoughts.getThought(promoted.id);
    expect(kept.parkStatus, ParkStatus.promoted);
    expect(kept.parkedUntil, isNull);
    expect(kept.reviewStatus, ReviewStatus.unreviewed);
    expect(controller.parkedThoughts, isEmpty);

    expect(controller.gravity!.totalThoughts, 1);
    final gravityIds = {
      ...controller.gravity!.clusters.expand((c) => c.thoughtIds),
      ...controller.gravity!.mutedThoughtIds,
    };
    expect(gravityIds, contains(promoted.id));
    expect(gravityIds, isNot(contains(faded.id)));
    expect(controller.trajectory!.totalThoughts, 1);
    expect(controller.temperature!.points.map((p) => p.thoughtId), [
      promoted.id,
    ]);
    expect(controller.headspace!.points.map((p) => p.thoughtId), [promoted.id]);
    expect(
      (await controller.thoughts.embeddingVectors()).containsKey(promoted.id),
      isTrue,
    );
  });

  testWidgets('settings edit, park toggle, and unpack triage actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = openMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedClock(fixedNow);
    final controller = _createController(db, clock);
    await tester.pumpWidget(
      DriftlineApp(controller: controller, autoSeed: false),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    final unpackField = find.byKey(const ValueKey('settings-unpack-window'));
    expect(tester.widget<TextField>(unpackField).controller!.text, '18:30');
    await tester.enterText(unpackField, '07:15');
    await tester.pumpAndSettle();
    expect(controller.unpackWindowLabel, '07:15');
    expect(
      await controller.thoughts.getSetting(dailyUnpackWindowSettingKey),
      '07:15',
    );
    await tester.tap(find.byKey(const ValueKey('settings-close')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('capture-input')),
      'A parked synthetic thought about fog.',
    );
    await tester.tap(find.byKey(const ValueKey('capture-park')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilterChip>(find.byKey(const ValueKey('capture-park')))
          .selected,
      isTrue,
    );
    expect(find.byKey(const ValueKey('capture-park-note')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('capture-submit')),
        matching: find.text('Park'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('capture-submit')));
    await tester.tap(find.byKey(const ValueKey('capture-submit')));
    await tester.pumpAndSettle();

    expect(controller.allThoughts, hasLength(1));
    final first = controller.allThoughts.single;
    expect(first.parkStatus, ParkStatus.parked);
    expect(
      first.parkedUntil,
      nextUnpackOccurrence(fixedNow, hour: 7, minute: 15),
    );
    expect(find.byKey(const ValueKey('lens-unpack-pill')), findsOneWidget);
    expect(find.text('Unpack (1)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lens-unpack-pill')));
    await tester.pumpAndSettle();
    expect(find.text('Lost its charge'), findsOneWidget);
    expect(find.text('Still matters'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('unpack-faded')));
    await tester.pumpAndSettle();
    expect(
      (await controller.thoughts.getThought(first.id)).parkStatus,
      ParkStatus.archivedFaded,
    );
    expect(find.text('Lost its charge'), findsNothing);
    expect(find.byKey(const ValueKey('lens-unpack-pill')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('capture-input')),
      'A second parked synthetic thought that still matters.',
    );
    await tester.tap(find.byKey(const ValueKey('capture-park')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('capture-submit')));
    await tester.tap(find.byKey(const ValueKey('capture-submit')));
    await tester.pumpAndSettle();
    final second = controller.allThoughts.firstWhere((t) => t.id != first.id);
    expect(second.parkStatus, ParkStatus.parked);

    await tester.tap(find.byKey(const ValueKey('lens-unpack-pill')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('unpack-promote')));
    await tester.pumpAndSettle();
    final promoted = await controller.thoughts.getThought(second.id);
    expect(promoted.parkStatus, ParkStatus.promoted);
    expect(promoted.reviewStatus, ReviewStatus.unreviewed);
    expect(controller.gravity!.totalThoughts, 1);
    expect(find.byKey(const ValueKey('lens-unpack-pill')), findsNothing);
  });

  testWidgets('unpack sheet opens automatically when the window arrives', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = openMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedClock(DateTime.utc(2026, 12, 29, 12));
    final controller = _createController(db, clock);
    await controller.initialize(autoSeed: false);
    final parked = await controller.captureThought(
      content: 'A due parked thought waiting for unpack.',
      park: true,
    );
    clock.set(parked.parkedUntil!);
    await controller.refresh();

    await tester.pumpWidget(
      DriftlineApp(controller: controller, autoSeed: false),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Lost its charge'), findsOneWidget);
    expect(find.text('Still matters'), findsOneWidget);
    expect(
      find.text('A due parked thought waiting for unpack.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('unpack-promote')));
    await tester.pumpAndSettle();
    expect(
      (await controller.thoughts.getThought(parked.id)).parkStatus,
      ParkStatus.promoted,
    );
  });
}
