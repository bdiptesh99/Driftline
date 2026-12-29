import 'package:flutter/foundation.dart';

enum LensKind {
  gravity('Gravity', 'what keeps returning'),
  trajectory('Trajectory', 'how threads move and merge'),
  temperature('Temperature', 'where it feels tense or steady'),
  headspace('Headspace', 'the shape of the last 30 days');

  const LensKind(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

/// UI-only lens state: which lens is visible and what is softly focused.
class LensController extends ChangeNotifier {
  LensKind selected = LensKind.gravity;
  String? focusedThoughtId;
  String? focusedClusterId;

  void selectLens(LensKind lens) {
    if (selected == lens) return;
    selected = lens;
    focusedThoughtId = null;
    focusedClusterId = null;
    notifyListeners();
  }

  void focusThought(String? thoughtId) {
    focusedThoughtId = thoughtId;
    notifyListeners();
  }

  void focusCluster(String? clusterId) {
    focusedClusterId = focusedClusterId == clusterId ? null : clusterId;
    notifyListeners();
  }

  void clearFocus() {
    if (focusedThoughtId == null && focusedClusterId == null) return;
    focusedThoughtId = null;
    focusedClusterId = null;
    notifyListeners();
  }
}
