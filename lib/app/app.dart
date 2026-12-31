import 'package:material_ui/material_ui.dart';

import 'driftline_controller.dart';
import 'home_shell.dart';
import 'theme.dart';

/// Provides the app controller to the widget tree and rebuilds dependents
/// whenever the controller notifies.
class DriftlineScope extends InheritedNotifier<DriftlineController> {
  const DriftlineScope({
    super.key,
    required DriftlineController controller,
    required super.child,
  }) : super(notifier: controller);

  static DriftlineController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<DriftlineScope>();
    assert(scope != null, 'DriftlineScope is missing above this context.');
    return scope!.notifier!;
  }
}

class DriftlineApp extends StatefulWidget {
  const DriftlineApp({
    super.key,
    required this.controller,
    this.autoSeed = false,
  });

  final DriftlineController controller;

  /// Optionally seeds the synthetic fixture into an empty vault. Off by
  /// default so a first launch always starts as a blank slate.
  final bool autoSeed;

  @override
  State<DriftlineApp> createState() => _DriftlineAppState();
}

class _DriftlineAppState extends State<DriftlineApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.initialize(autoSeed: widget.autoSeed);
  }

  @override
  Widget build(BuildContext context) {
    return DriftlineScope(
      controller: widget.controller,
      child: MaterialApp(
        title: 'Driftline',
        debugShowCheckedModeBanner: false,
        theme: buildDriftlineTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
