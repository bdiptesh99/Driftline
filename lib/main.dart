import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/driftline_controller.dart';
import 'core/clock.dart';
import 'data/platform/database_opener.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = DriftlineController(
    db: openAppDatabase(),
    clock: const SystemClock(),
  );
  runApp(DriftlineApp(controller: controller));
}
