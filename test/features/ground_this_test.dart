import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/data/db/app_database.dart';
import 'package:driftline/domain/edge.dart';
import 'package:driftline/domain/thought.dart';
import 'package:driftline/features/inspector/inspector_drawer.dart';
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

Future<void> _pumpInspector(
  WidgetTester tester,
  DriftlineController controller,
  String thoughtId,
) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(0.75)),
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
  testWidgets('Ground this only shows for reviewed Tension thoughts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(620, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = openMemoryDatabase();
    addTearDown(db.close);
    final controller = _createController(
      db,
      FixedClock(DateTime.utc(2026, 12, 29, 12)),
    );
    await controller.initialize(autoSeed: false);

    final unreviewed = await controller.captureThought(
      content: 'An unreviewed thought about deadline pressure.',
    );
    await controller.overrideState(unreviewed.id, ThoughtState.tension);
    await _pumpInspector(tester, controller, unreviewed.id);
    expect(find.byKey(const ValueKey('ground-this-button')), findsNothing);

    final reviewedAnchor = await controller.captureThought(
      content: 'A reviewed thought that is already an anchor.',
    );
    await controller.saveBlindReview(
      reviewedAnchor.id,
      state: ThoughtState.anchor,
    );
    await _pumpInspector(tester, controller, reviewedAnchor.id);
    expect(find.byKey(const ValueKey('ground-this-button')), findsNothing);

    final reviewedTension = await controller.captureThought(
      content: 'A reviewed thought that is still tension.',
    );
    await controller.saveBlindReview(
      reviewedTension.id,
      state: ThoughtState.tension,
    );
    await _pumpInspector(tester, controller, reviewedTension.id);
    expect(find.byKey(const ValueKey('ground-this-button')), findsOneWidget);
    expect(find.text('Ground this'), findsOneWidget);
  });

  testWidgets('Ground this creates a reviewed Anchor and accepted Steadies', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(620, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = openMemoryDatabase();
    addTearDown(db.close);
    final controller = _createController(
      db,
      FixedClock(DateTime.utc(2026, 12, 29, 12)),
    );
    await controller.initialize(autoSeed: false);
    final original = await controller.captureThought(
      content: 'A reviewed tension thought about a difficult conversation.',
    );
    await controller.saveBlindReview(original.id, state: ThoughtState.tension);
    await _pumpInspector(tester, controller, original.id);

    final groundButton = find.byKey(const ValueKey('ground-this-button'));
    await tester.ensureVisible(groundButton);
    await tester.tap(groundButton);
    await tester.pumpAndSettle();

    final question = find.byKey(const ValueKey('ground-this-question'));
    await tester.ensureVisible(question);
    expect(
      tester.widget<Text>(question).data,
      'What exact moment triggered this?',
    );
    await tester.tap(find.byKey(const ValueKey('ground-this-another')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(question).data,
      "What's one small thing within your control today?",
    );
    await tester.tap(find.byKey(const ValueKey('ground-this-another')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(question).data,
      "What actually happened vs. what's the story?",
    );

    final reply = find.byKey(const ValueKey('ground-this-reply'));
    await tester.ensureVisible(reply);
    await tester.enterText(reply, 'I emailed Alex at 9:12 to ask for details.');
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('ground-this-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    final anchor = controller.allThoughts.singleWhere(
      (thought) =>
          thought.content == 'I emailed Alex at 9:12 to ask for details.',
    );
    expect(anchor.state, ThoughtState.anchor);
    expect(anchor.reviewStatus, ReviewStatus.reviewed);

    final edges = controller.edgesForThought(original.id);
    expect(edges, hasLength(1));
    final edge = edges.single;
    expect(edge.kind, EdgeKind.steadies);
    expect(edge.status, EdgeStatus.accepted);
    expect(edge.fromThoughtId, anchor.id);
    expect(edge.toThoughtId, original.id);

    expect(find.byKey(const ValueKey('ground-this-prompt')), findsNothing);
    expect(find.byKey(const ValueKey('ground-this-button')), findsOneWidget);
    expect(find.byKey(ValueKey('edge-card-${edge.id}')), findsOneWidget);
  });
}
