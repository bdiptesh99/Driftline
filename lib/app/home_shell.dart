import 'package:material_ui/material_ui.dart';

import '../features/capture/capture_panel.dart';
import '../features/inspector/inspector_drawer.dart';
import '../features/lens/lens_panel.dart';
import '../features/settings/settings_dialog.dart';
import 'app.dart';
import 'driftline_controller.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _inspectedThoughtId;

  void _openInspector(String thoughtId) {
    setState(() => _inspectedThoughtId = thoughtId);
    _scaffoldKey.currentState?.openEndDrawer();
  }

  void _closeInspector() {
    _scaffoldKey.currentState?.closeEndDrawer();
    if (_inspectedThoughtId != null) {
      setState(() => _inspectedThoughtId = null);
    }
  }

  void _clearInspectorAfterDelete() {
    _scaffoldKey.currentState?.closeEndDrawer();
    if (_inspectedThoughtId != null) {
      setState(() => _inspectedThoughtId = null);
    }
  }

  void _openSettings(DriftlineController app) {
    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(app: app),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = DriftlineScope.of(context);
    final Widget content;
    if (!app.initialized) {
      content = _BootView(
        loading: app.loading,
        error: app.error,
        onRetry: () => app.initialize(),
      );
    } else {
      content = LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1040;
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 392,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 0, 20),
                    child: CapturePanel(app: app, onInspect: _openInspector),
                  ),
                ),
                const SizedBox(width: 22),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(0, 6, 24, 28),
                    child: LensPanel(app: app, onInspect: _openInspector),
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CapturePanel(app: app, onInspect: _openInspector),
                const SizedBox(height: 16),
                LensPanel(app: app, onInspect: _openInspector),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: DriftColors.ink,
      resizeToAvoidBottomInset: false,
      endDrawerEnableOpenDragGesture: false,
      endDrawer: InspectorDrawer(
        app: app,
        thoughtId: _inspectedThoughtId,
        onClose: _closeInspector,
        onOpenThought: (thoughtId) {
          setState(() => _inspectedThoughtId = thoughtId);
        },
        onDeleted: _clearInspectorAfterDelete,
      ),
      body: AnimatedPadding(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(
                initialized: app.initialized,
                thoughtCount: app.allThoughts.length,
                onSettings: () => _openSettings(app),
              ),
              Expanded(child: content),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.initialized,
    required this.thoughtCount,
    required this.onSettings,
  });

  final bool initialized;
  final int thoughtCount;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 10, 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [DriftColors.accent, DriftColors.anchor],
                  ),
                ),
                child: const Icon(
                  Icons.grain,
                  size: 19,
                  color: DriftColors.ink,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Driftline',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 12),
              if (width > 620)
                Expanded(
                  child: Text(
                    'a private place for thoughts · no scores, no streaks',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                )
              else
                const Spacer(),
              if (initialized && width > 430) ...[
                QuietPill(
                  label:
                      '$thoughtCount thought'
                      '${thoughtCount == 1 ? '' : 's'} · last 30d',
                  color: DriftColors.textSecondary,
                  icon: Icons.lock_outline,
                ),
                const SizedBox(width: 4),
              ],
              IconButton(
                key: const ValueKey('settings-button'),
                tooltip: 'Settings & sync',
                onPressed: onSettings,
                icon: const Icon(Icons.tune, size: 20),
                color: DriftColors.textSecondary,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BootView extends StatelessWidget {
  const _BootView({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (error == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: DriftColors.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text('Opening your local vault…', style: theme.textTheme.bodySmall),
          ],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 28,
                color: DriftColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'Driftline could not open the local vault yet.',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              if (loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                OutlinedButton.icon(
                  key: const ValueKey('boot-retry'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Try again'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
