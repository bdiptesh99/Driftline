import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/formatting.dart';
import '../../domain/lens_models.dart';
import '../../domain/thought.dart';

String _plural(int count, String word) =>
    '$count $word${count == 1 ? '' : 's'}';

class GravityBubbleLayout {
  const GravityBubbleLayout({
    required this.cluster,
    required this.center,
    required this.radius,
  });

  final GravityCluster cluster;
  final Offset center;
  final double radius;
}

List<GravityBubbleLayout> layoutGravityBubbles(GravityLens lens, Size size) {
  if (lens.clusters.isEmpty) return const [];
  final count = lens.clusters.length;
  final maxSize = lens.clusters
      .map((cluster) => cluster.size)
      .reduce(math.max)
      .toDouble();
  final shortest = math.min(size.width, size.height);
  final maxRadius = shortest * 0.105;
  final center = Offset(size.width / 2, size.height * 0.46);
  final orbitX = math.max(0.0, size.width / 2 - maxRadius - 22);
  final orbitY = math.max(0.0, size.height * 0.43 - maxRadius - 14);
  return [
    for (var index = 0; index < count; index++)
      () {
        final cluster = lens.clusters[index];
        final angle = count == 1
            ? 0.0
            : 2 * math.pi * index / count - math.pi / 2;
        final radius =
            shortest * (0.055 + 0.05 * math.sqrt(cluster.size / maxSize));
        return GravityBubbleLayout(
          cluster: cluster,
          center: count == 1
              ? center
              : center +
                    Offset(math.cos(angle) * orbitX, math.sin(angle) * orbitY),
          radius: radius,
        );
      }(),
  ];
}

bool _isReviewed(Thought thought) =>
    thought.reviewStatus == ReviewStatus.reviewed;

ThoughtState? _reviewedDominantState(
  GravityCluster cluster,
  Map<String, Thought> thoughtById,
) {
  final counts = <ThoughtState, int>{};
  for (final thoughtId in cluster.thoughtIds) {
    final thought = thoughtById[thoughtId];
    if (thought == null || !_isReviewed(thought)) continue;
    counts[thought.state] = (counts[thought.state] ?? 0) + 1;
  }
  if (counts.isEmpty) return null;
  return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

Color _gravityClusterColor(
  GravityCluster cluster,
  Map<String, Thought> thoughtById,
) {
  if (!cluster.isReviewed) return DriftColors.textMuted;
  final reviewedState = _reviewedDominantState(cluster, thoughtById);
  return reviewedState == null
      ? DriftColors.textMuted
      : stateColor(reviewedState);
}

List<Offset> layoutMutedDots(GravityLens lens, Size size) {
  final dots = <Offset>[];
  final y = size.height - 14;
  const spacing = 13.0;
  const startX = 18.0;
  final available = math.max(0, ((size.width - 36) / spacing).floor());
  final count = math.min(lens.mutedThoughtIds.length, available);
  for (var index = 0; index < count; index++) {
    dots.add(Offset(startX + index * spacing, y));
  }
  return dots;
}

class GravityView extends StatelessWidget {
  const GravityView({
    super.key,
    required this.lens,
    required this.thoughts,
    required this.focusedClusterId,
    required this.onFocusCluster,
    required this.onInspect,
    this.onRenameCluster,
    this.onResetClusterLabel,
  });

  final GravityLens lens;
  final List<Thought> thoughts;
  final String? focusedClusterId;
  final void Function(String clusterId) onFocusCluster;
  final void Function(String thoughtId) onInspect;
  final Future<void> Function(String clusterId, String label)? onRenameCluster;
  final Future<void> Function(String clusterId)? onResetClusterLabel;

  Future<void> _renameCluster(
    BuildContext context,
    GravityCluster cluster,
  ) async {
    final controller = TextEditingController(text: cluster.label);
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename cluster'),
        content: TextField(
          key: const ValueKey('cluster-rename-field'),
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(hintText: 'Cluster name'),
        ),
        actions: [
          if (cluster.isManualLabel && onResetClusterLabel != null)
            TextButton(
              key: const ValueKey('cluster-rename-reset'),
              onPressed: () => Navigator.of(dialogContext).pop('__reset__'),
              child: const Text('Use inferred'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('cluster-rename-save'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    if (result == '__reset__') {
      await onResetClusterLabel?.call(cluster.id);
      return;
    }
    if (result.isEmpty) return;
    await onRenameCluster?.call(cluster.id, result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thoughtById = {for (final thought in thoughts) thought.id: thought};
    final clusterColors = {
      for (final cluster in lens.clusters)
        cluster.id: _gravityClusterColor(cluster, thoughtById),
    };
    GravityCluster? focused;
    for (final cluster in lens.clusters) {
      if (cluster.id == focusedClusterId) focused = cluster;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            QuietPill(
              label:
                  '${lens.totalThoughts} thoughts · last ${lens.windowDays}d',
              icon: Icons.blur_on,
            ),
            QuietPill(
              label: _plural(lens.clusters.length, 'recurring cluster'),
              color: DriftColors.accent,
              icon: Icons.grain,
            ),
            QuietPill(
              label: '${lens.mutedThoughtCount} muted noise',
              color: DriftColors.textMuted,
              icon: Icons.graphic_eq,
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, 292);
            final layout = layoutGravityBubbles(lens, size);
            final mutedDots = layoutMutedDots(lens, size);
            return SizedBox(
              height: size.height,
              width: double.infinity,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final position = details.localPosition;
                  for (final bubble in layout.reversed) {
                    if ((position - bubble.center).distance <= bubble.radius) {
                      onFocusCluster(bubble.cluster.id);
                      return;
                    }
                  }
                  for (
                    var index = 0;
                    index < mutedDots.length &&
                        index < lens.mutedThoughtIds.length;
                    index++
                  ) {
                    if ((position - mutedDots[index]).distance <= 12) {
                      onInspect(lens.mutedThoughtIds[index]);
                      return;
                    }
                  }
                },
                child: CustomPaint(
                  painter: _GravityPainter(
                    layout: layout,
                    mutedDots: mutedDots,
                    mutedIds: lens.mutedThoughtIds,
                    focusedClusterId: focusedClusterId,
                    clusterColors: clusterColors,
                  ),
                  child: Semantics(
                    label:
                        'Gravity bubble chart with '
                        '${_plural(lens.clusters.length, 'recurring cluster')} '
                        'and '
                        '${_plural(lens.mutedThoughtCount, 'muted one-off thought')}.',
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            );
          },
        ),
        Text(
          'Size shows recurrence; brightness shows recency. '
          'Tap a cluster to bring it forward.',
          style: theme.textTheme.labelSmall,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cluster in lens.clusters)
              FilterChip(
                key: ValueKey('gravity-cluster-${cluster.id}'),
                selected: cluster.id == focusedClusterId,
                onSelected: (_) => onFocusCluster(cluster.id),
                avatar: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: clusterColors[cluster.id] ?? DriftColors.textMuted,
                  ),
                ),
                label: Text('${cluster.label} · ${cluster.size}'),
              ),
          ],
        ),
        if (focused != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DriftColors.surfaceRaised.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: DriftColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        focused.label,
                        key: const ValueKey('gravity-focused-label'),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (onRenameCluster != null)
                      IconButton(
                        key: ValueKey('gravity-rename-${focused.id}'),
                        tooltip: 'Rename cluster',
                        onPressed: () => _renameCluster(context, focused!),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        color: DriftColors.textMuted,
                        visualDensity: VisualDensity.compact,
                      ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${focused.size} thoughts · '
                        '${(focused.brightness * 100).round()}% bright',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
                if (focused.terms.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    focused.terms.take(6).join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                for (final thoughtId in focused.thoughtIds)
                  if (thoughtById[thoughtId] != null)
                    _ThoughtRow(
                      thought: thoughtById[thoughtId]!,
                      onTap: () => onInspect(thoughtId),
                    ),
              ],
            ),
          ),
        ] else if (lens.mutedThoughtIds.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Muted one-off noise', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final thoughtId in lens.mutedThoughtIds)
                if (thoughtById[thoughtId] != null)
                  ActionChip(
                    key: ValueKey('gravity-muted-$thoughtId'),
                    onPressed: () => onInspect(thoughtId),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        thoughtById[thoughtId]!.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    backgroundColor: DriftColors.surface.withValues(alpha: 0.5),
                  ),
            ],
          ),
        ],
      ],
    );
  }
}

class _GravityPainter extends CustomPainter {
  _GravityPainter({
    required this.layout,
    required this.mutedDots,
    required this.mutedIds,
    required this.focusedClusterId,
    required this.clusterColors,
  });

  final List<GravityBubbleLayout> layout;
  final List<Offset> mutedDots;
  final List<String> mutedIds;
  final String? focusedClusterId;
  final Map<String, Color> clusterColors;

  @override
  void paint(Canvas canvas, Size size) {
    final backdrop = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.1),
        radius: 0.9,
        colors: [
          DriftColors.accent.withValues(alpha: 0.06),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, backdrop);

    for (final bubble in layout) {
      final cluster = bubble.cluster;
      final color = clusterColors[cluster.id] ?? DriftColors.textMuted;
      final dimmed = focusedClusterId != null && focusedClusterId != cluster.id;
      final alpha = dimmed ? 0.18 : 1.0;
      final glowAlpha = ((0.16 + 0.3 * cluster.brightness) * alpha).clamp(
        0.0,
        1.0,
      );

      final glowPaint = Paint()
        ..shader =
            RadialGradient(
              colors: [
                color.withValues(alpha: glowAlpha),
                color.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: bubble.center,
                radius: bubble.radius * 1.75,
              ),
            );
      canvas.drawCircle(bubble.center, bubble.radius * 1.75, glowPaint);

      final fillPaint = Paint()
        ..shader =
            RadialGradient(
              center: const Alignment(-0.25, -0.3),
              colors: [
                Color.lerp(color, Colors.white, 0.28)!.withValues(
                  alpha: (0.35 + 0.35 * cluster.brightness) * alpha,
                ),
                color.withValues(
                  alpha: (0.16 + 0.2 * cluster.brightness) * alpha,
                ),
              ],
            ).createShader(
              Rect.fromCircle(center: bubble.center, radius: bubble.radius),
            );
      canvas.drawCircle(bubble.center, bubble.radius, fillPaint);

      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = focusedClusterId == cluster.id ? 2.2 : 1.1
        ..color = focusedClusterId == cluster.id
            ? color.withValues(alpha: 0.95)
            : color.withValues(alpha: 0.45 * alpha);
      canvas.drawCircle(bubble.center, bubble.radius, ringPaint);

      _drawClusterText(canvas, bubble, alpha);
    }

    for (
      var index = 0;
      index < mutedDots.length && index < mutedIds.length;
      index++
    ) {
      final paint = Paint()
        ..color = DriftColors.textMuted.withValues(alpha: 0.45);
      canvas.drawCircle(mutedDots[index], 2.4, paint);
    }
  }

  void _drawClusterText(
    Canvas canvas,
    GravityBubbleLayout bubble,
    double alpha,
  ) {
    final maxWidth = bubble.radius * 1.75;
    final label = TextPainter(
      text: TextSpan(
        text: bubble.cluster.label,
        style: TextStyle(
          color: DriftColors.textPrimary.withValues(alpha: 0.92 * alpha),
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    final count = TextPainter(
      text: TextSpan(
        text: '${bubble.cluster.size}',
        style: TextStyle(
          color: DriftColors.textSecondary.withValues(alpha: 0.8 * alpha),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    final totalHeight = label.height + 2 + count.height;
    final top = bubble.center.dy - totalHeight / 2;
    label.paint(canvas, Offset(bubble.center.dx - label.width / 2, top));
    count.paint(
      canvas,
      Offset(bubble.center.dx - count.width / 2, top + label.height + 2),
    );
  }

  @override
  bool shouldRepaint(_GravityPainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.mutedDots != mutedDots ||
        oldDelegate.focusedClusterId != focusedClusterId ||
        oldDelegate.clusterColors != clusterColors;
  }
}

class _ThoughtRow extends StatelessWidget {
  const _ThoughtRow({required this.thought, required this.onTap});

  final Thought thought;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: ValueKey('thought-link-${thought.id}'),
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isReviewed(thought)
                      ? stateColor(thought.state)
                      : DriftColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                thought.preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: DriftColors.textPrimary,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${formatTemperatureValue(resolveTemperatureDisplay(thought))}°',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Local display helper kept here to avoid a widget->lens import cycle.
double resolveTemperatureDisplay(Thought thought) {
  if (thought.temperature != null) return thought.temperature!.toDouble();
  return thought.inferredTemperature ??
      stateFallbackTemperature[thought.state] ??
      3.0;
}

const Map<ThoughtState, double> stateFallbackTemperature = {
  ThoughtState.decision: 4.0,
  ThoughtState.anchor: 4.2,
  ThoughtState.spark: 3.0,
  ThoughtState.tension: 2.0,
};
