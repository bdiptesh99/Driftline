import 'package:flutter/widgets.dart';

import '../../app/driftline_controller.dart';
import '../../domain/vent.dart';

/// Local draft state for the single zero-friction capture input.
class CaptureController extends ChangeNotifier {
  CaptureController({required this.app}) {
    textController.addListener(_onTextChanged);
  }

  final DriftlineController app;
  final TextEditingController textController = TextEditingController();

  int? temperature;
  bool ventEnabled = false;
  VentMode ventMode = VentMode.burn; // Burn is the default when vent is on.
  String emotion = ventEmotionOptions.first;
  bool submitting = false;
  String? error;
  String? confirmation;

  bool get hasText => textController.text.trim().isNotEmpty;

  void _onTextChanged() {
    if (error != null) error = null;
    notifyListeners();
  }

  void selectTemperature(int? value) {
    temperature = value;
    notifyListeners();
  }

  void setVentEnabled(bool enabled) {
    ventEnabled = enabled;
    if (enabled) {
      ventMode = VentMode.burn;
    }
    confirmation = null;
    notifyListeners();
  }

  void setVentMode(VentMode mode) {
    ventMode = mode;
    notifyListeners();
  }

  void setEmotion(String value) {
    emotion = value;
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
      final chosenMode = ventEnabled ? ventMode : VentMode.none;
      await app.captureThought(
        content: raw,
        temperature: temperature,
        ventMode: chosenMode,
        emotion: ventEnabled ? emotion : null,
      );
      switch (chosenMode) {
        case VentMode.none:
          confirmation = 'Kept in your vault.';
        case VentMode.burn:
          confirmation = 'Burned to a pulse — the words were not stored.';
        case VentMode.seal:
          confirmation = 'Sealed in the hidden local layer.';
      }
      textController.clear();
      temperature = null;
      ventEnabled = false;
      ventMode = VentMode.burn;
      emotion = ventEmotionOptions.first;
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
