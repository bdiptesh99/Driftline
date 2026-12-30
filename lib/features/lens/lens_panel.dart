import 'package:material_ui/material_ui.dart';

import '../../app/driftline_controller.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../domain/thought.dart';
import '../../domain/vent.dart';
import 'gravity_view.dart';
import 'headspace_view.dart';
import 'lens_controller.dart';
import 'temperature_view.dart';
import 'trajectory_view.dart';

class LensPanel extends StatefulWidget {
  const LensPanel({super.key, required this.app, required this.onInspect});

  final DriftlineController app;
  final void Function(String thoughtId) onInspect;

  @override
  State<LensPanel> createState() => _LensPanelState();
}

class _LensPanelState extends State<LensPanel> {
  final LensController _controller = LensController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData _iconFor(LensKind lens) {
    switch (lens) {
      case LensKind.gravity:
        return Icons.grain;
      case LensKind.trajectory:
        return Icons.timeline;
      case LensKind.temperature:
        return Icons.thermostat_outlined;
      case LensKind.headspace:
        return Icons.bubble_chart_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final selected = _controller.selected;
        final focusedCluster = _controller.focusedClusterId;
        final unreviewed =
            app.allThoughts
                .where(
                  (thought) =>
                      !thought.isDeleted &&
                      thought.reviewStatus == ReviewStatus.unreviewed &&
                      thought.ventMode != VentMode.vent,
                )
                .toList()
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeading(
              title: 'Lens',
              subtitle:
                  'Your last 30 days, held lightly. '
                  'Patterns are offered, never diagnosed.',
              trailing: QuietPill(
                label: '${app.allThoughts.length} thoughts',
                icon: Icons.fiber_manual_record,
                color: DriftColors.accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Quiet mode: nothing here is a score, streak, or verdict.',
              style: theme.textTheme.labelSmall,
            ),
            if (unreviewed.isNotEmpty) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  key: const ValueKey('lens-review-pill'),
                  onTap: () => widget.onInspect(unreviewed.first.id),
                  borderRadius: BorderRadius.circular(999),
                  child: QuietPill(
                    label: 'Review (${unreviewed.length})',
                    icon: Icons.rate_review_outlined,
                    color: DriftColors.accent,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final lens in LensKind.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ValueKey('lens-tab-${lens.name}'),
                        avatar: Icon(
                          _iconFor(lens),
                          size: 15,
                          color: selected == lens
                              ? DriftColors.accent
                              : DriftColors.textSecondary,
                        ),
                        label: Text(lens.label),
                        selected: selected == lens,
                        onSelected: (_) => _controller.selectLens(lens),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_iconFor(selected), size: 18, color: DriftColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(selected.label, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 1),
                      Text(selected.subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (app.allThoughts.isEmpty)
              PanelCard(
                color: DriftColors.surfaceRaised.withValues(alpha: 0.4),
                padding: const EdgeInsets.all(18),
                child: Text(
                  'The lens is quiet for now. Capture a thought and a few '
                  'threads will begin to appear here.',
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              switch (selected) {
                LensKind.gravity =>
                  app.gravity == null
                      ? const SizedBox.shrink()
                      : GravityView(
                          lens: app.gravity!,
                          thoughts: app.allThoughts,
                          focusedClusterId: focusedCluster,
                          onFocusCluster: _controller.focusCluster,
                          onInspect: widget.onInspect,
                          onRenameCluster: app.renameCluster,
                          onResetClusterLabel: app.clearClusterLabel,
                        ),
                LensKind.trajectory =>
                  app.trajectory == null
                      ? const SizedBox.shrink()
                      : TrajectoryView(
                          lens: app.trajectory!,
                          thoughts: app.allThoughts,
                          onInspect: widget.onInspect,
                        ),
                LensKind.temperature =>
                  app.temperature == null
                      ? const SizedBox.shrink()
                      : TemperatureView(
                          lens: app.temperature!,
                          thoughts: app.allThoughts,
                          onInspect: widget.onInspect,
                        ),
                LensKind.headspace =>
                  app.headspace == null
                      ? const SizedBox.shrink()
                      : HeadspaceView(
                          lens: app.headspace!,
                          focusedClusterId: focusedCluster,
                          onFocusCluster: _controller.focusCluster,
                          onInspect: widget.onInspect,
                        ),
              },
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.touch_app_outlined,
                    size: 14,
                    color: DriftColors.textMuted,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Tap any thought to open the quiet inspector. Suggested '
                    'edges stay faint and dotted until you accept or dismiss '
                    'them there.',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
            if (app.nudgeMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                key: const ValueKey('nudge-note'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: DriftColors.accent.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: DriftColors.accent.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.spa_outlined,
                      size: 15,
                      color: DriftColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        app.nudgeMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: DriftColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
