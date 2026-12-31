import 'package:flutter/widgets.dart';

import '../../app/driftline_controller.dart';
import '../../domain/emotion.dart';
import '../../domain/vent.dart';

/// Local draft state for the open-canvas capture surface.
class CaptureController extends ChangeNotifier {
  CaptureController({required this.app}) {
    textController.addListener(_onTextChanged);
  }

  final DriftlineController app;
  final TextEditingController textController = TextEditingController();

  /// Null means `Mood: Auto` — emotion is inferred locally on submit.
  RawEmotion? mood;
  bool moodTrayOpen = false;
  bool ventEnabled = false;
  bool parkEnabled = false;
  bool submitting = false;
  bool justReleased = false;
  String? error;
  String? confirmation;

  /// Most recently captured thought, used for the quiet "Review now" link.
  String? lastCapturedId;

  bool get hasText => textController.text.trim().isNotEmpty;

  String get moodLabel => mood == null ? 'Mood: Auto' : 'Mood: ${mood!.label}';

  void _onTextChanged() {
    if (error != null) error = null;
    if (justReleased && hasText) justReleased = false;
    notifyListeners();
  }

  void toggleMoodTray() {
    moodTrayOpen = !moodTrayOpen;
    notifyListeners();
  }

  /// Sets an explicit emotion override, or null to return to Auto.
  void selectMood(RawEmotion? value) {
    mood = value;
    moodTrayOpen = false;
    notifyListeners();
  }

  void setVentEnabled(bool enabled) {
    ventEnabled = enabled;
    if (enabled) justReleased = false;
    confirmation = null;
    notifyListeners();
  }

  void setParkEnabled(bool enabled) {
    parkEnabled = enabled;
    if (enabled) justReleased = false;
    confirmation = null;
    notifyListeners();
  }

  void dismissConfirmation() {
    confirmation = null;
    notifyListeners();
  }

  Future<bool> submit() async {
    if (submitting) return false;
    error = null;
    confirmation = null;
    final raw = textController.text;
    if (raw.trim().isEmpty) {
      error = 'Write something first — even a fragment is enough.';
      notifyListeners();
      return false;
    }
    submitting = true;
    notifyListeners();
    try {
      final wasVent = ventEnabled;
      final wasPark = parkEnabled;
      final selectedMood = mood;
      final saved = await app.captureThought(
        content: raw,
        ventMode: wasVent ? VentMode.vent : VentMode.none,
        emotion: selectedMood?.wire,
        park: wasPark,
      );
      lastCapturedId = saved.id;
      if (wasPark) {
        confirmation = 'Parked · Returns at ${app.unpackWindowLabel}';
        justReleased = false;
      } else if (wasVent) {
        confirmation = 'Released · Logged as ${saved.emotion.label}';
        justReleased = true;
      } else {
        confirmation = 'Kept in your vault.';
        justReleased = false;
      }
      textController.clear();
      mood = null;
      moodTrayOpen = false;
      ventEnabled = false;
      parkEnabled = false;
      submitting = false;
      notifyListeners();
      return true;
    } on ArgumentError catch (argument) {
      final message = argument.message;
      error = message is String
          ? message
          : 'That thought could not be saved. Try a shorter version.';
    } catch (_) {
      error = 'Could not save that thought just now. It was not sent anywhere.';
    }
    submitting = false;
    notifyListeners();
    return false;
  }

  @override
  void dispose() {
    textController.removeListener(_onTextChanged);
    textController.dispose();
    super.dispose();
  }
}
