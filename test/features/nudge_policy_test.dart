import 'package:driftline/features/nudges/nudge_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nudges are off by default and never prompt when opted out', () {
    final policy = NudgePolicy();
    expect(policy.optIn, isFalse);
    expect(
      policy.maybePrompt(thoughtCount: 10, fogLoopCount: 2, anchorCount: 1),
      isNull,
    );
    expect(policy.promptedThisSession, isFalse);
  });

  test('opted-in nudge shows at most once per session', () {
    final policy = NudgePolicy(optIn: true);
    final first = policy.maybePrompt(
      thoughtCount: 10,
      fogLoopCount: 2,
      anchorCount: 1,
    );
    expect(first, isNotNull);
    expect(first, contains('soft note'));
    expect(policy.promptedThisSession, isTrue);
    expect(
      policy.maybePrompt(thoughtCount: 10, fogLoopCount: 2, anchorCount: 1),
      isNull,
    );

    policy.startNewSession();
    expect(
      policy.maybePrompt(thoughtCount: 10, fogLoopCount: 2, anchorCount: 1),
      isNotNull,
    );
  });

  test('needs a small amount of data and varies gently by lens state', () {
    final policy = NudgePolicy(optIn: true);
    expect(
      policy.maybePrompt(thoughtCount: 1, fogLoopCount: 0, anchorCount: 0),
      isNull,
    );
    expect(policy.promptedThisSession, isFalse);

    final fog = policy.maybePrompt(
      thoughtCount: 5,
      fogLoopCount: 1,
      anchorCount: 2,
    );
    expect(fog, contains('tension'));

    final second = NudgePolicy(optIn: true);
    expect(
      second.maybePrompt(thoughtCount: 5, fogLoopCount: 0, anchorCount: 1),
      contains('steadier'),
    );

    final third = NudgePolicy(optIn: true);
    expect(
      third.maybePrompt(thoughtCount: 5, fogLoopCount: 0, anchorCount: 0),
      contains('echo'),
    );
  });

  test('toggling opt-in on allows a prompt later in the same session', () {
    final policy = NudgePolicy();
    policy.maybePrompt(thoughtCount: 5, fogLoopCount: 0, anchorCount: 0);
    policy.setOptIn(true);
    expect(
      policy.maybePrompt(thoughtCount: 5, fogLoopCount: 0, anchorCount: 0),
      isNotNull,
    );
    policy.setOptIn(false);
    policy.startNewSession();
    expect(
      policy.maybePrompt(thoughtCount: 5, fogLoopCount: 0, anchorCount: 0),
      isNull,
    );
  });
}
