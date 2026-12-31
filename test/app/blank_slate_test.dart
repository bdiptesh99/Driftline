import 'package:driftline/app/app.dart';
import 'package:driftline/app/driftline_controller.dart';
import 'package:driftline/core/clock.dart';
import 'package:driftline/inference/deterministic_embeddings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

void main() {
  testWidgets('first launch opens with a blank vault', (tester) async {
    final controller = DriftlineController(
      db: openMemoryDatabase(),
      clock: FixedClock(fixedNow),
      engineLoader: () async =>
          DeterministicEmbeddingsAdapter(fallbackReason: 'test'),
    );
    addTearDown(controller.db.close);

    await tester.pumpWidget(DriftlineApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.error, isNull);
    expect(controller.fixtureSeeded, isFalse);
    expect(controller.allThoughts, isEmpty);
    expect(controller.allEdges, isEmpty);
  });
}
