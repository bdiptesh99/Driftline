/// Strictly opt-in, subtle nudges: at most one line per session, never a
/// modal, pop-up, streak, or guilt mechanic.
///
/// The opt-in preference is persisted in `app_settings`; the "already shown"
/// flag intentionally lives only in memory so a new session starts fresh.
class NudgePolicy {
  NudgePolicy({this.optIn = false});

  bool optIn;
  bool _promptedThisSession = false;

  bool get promptedThisSession => _promptedThisSession;

  void setOptIn(bool value) {
    optIn = value;
  }

  /// Called when a new app session starts; resets only the in-memory flag.
  void startNewSession() {
    _promptedThisSession = false;
  }

  /// Returns a single calm observation if opted in and not yet shown.
  String? maybePrompt({
    required int thoughtCount,
    required int fogLoopCount,
    required int anchorCount,
  }) {
    if (!optIn || _promptedThisSession || thoughtCount < 3) return null;
    _promptedThisSession = true;
    if (fogLoopCount > 0) {
      return 'A soft note: tension is clustering in recent thoughts. '
          'Nothing to do — just notice it.';
    }
    if (anchorCount > 0) {
      return 'A soft note: steadier threads are forming in recent thoughts.';
    }
    return 'A soft note: a few threads are starting to echo in recent thoughts.';
  }
}
