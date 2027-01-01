import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../core/formatting.dart';
import '../../domain/lens_models.dart';
import '../../domain/thought.dart';
import '../../lenses/temperature_lens.dart';

String _plural(int count, String word) =>
    '$count $word${count == 1 ? '' : 's'}';

Color _emotionBandColor(String band) => switch (band) {
  'calm' => DriftColors.accent,
  'tense' => DriftColors.tension,
  _ => DriftColors.textSecondary,
};

const double _tempLeft = 28;
const double _tempRight = 18;
const double _tempTop = 18;
const double _tempBottom = 24;

Offset _temperatureOffset(
  TemperaturePoint point,
  TemperatureLens lens,
  Size size,
) {
  final plotWidth = math.max(1.0, size.width - _tempLeft - _tempRight);
  final plotHeight = math.max(1.0, size.height - _tempTop - _tempBottom);
  final x =
      _tempLeft +
      plotWidth *
          (point.day.clamp(0.0, lens.windowDays.toDouble()) / lens.windowDays);
  final normalized = ((point.value.clamp(1.0, 5.0) - 1.0) / 4.0);
  final y = _tempTop + plotHeight * (1.0 - normalized);
  return Offset(x, y);
}

class TemperatureView extends StatelessWidget {
  const TemperatureView({
    super.key,
    required this.lens,
    required this.thoughts,
    required this.onInspect,
  });

  final TemperatureLens lens;
  final List<Thought> thoughts;
  final void Function(String thoughtId) onInspect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thoughtById = {for (final thought in thoughts) thought.id: thought};
    // Derived from lens.points on every build, so a review is reflected
    // immediately; unreviewed points never enter the breakdown.
    final breakdown = reviewedEmotionBreakdown(lens.points);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            QuietPill(
              label: '${lens.totalThoughts} thoughts · ${lens.windowDays}d',
              icon: Icons.thermostat_outlined,
            ),
            QuietPill(
              label: _plural(lens.anchors.length, 'anchor reflection'),
              color: DriftColors.anchor,
              icon: Icons.self_improvement_outlined,
            ),
            QuietPill(
              label: _plural(lens.fogLoops.length, 'fog loop'),
              color: DriftColors.tension,
              icon: Icons.cloud_outlined,
            ),
            QuietPill(
              label: _plural(lens.clusterCount, 'cluster'),
              color: DriftColors.textSecondary,
              icon: Icons.grain,
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, 176);
            return SizedBox(
              height: size.height,
              width: double.infinity,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  String? closestId;
                  var closest = 20.0;
                  for (final point in lens.points) {
                    final position = _temperatureOffset(point, lens, size);
                    final distance =
                        (position - details.localPosition).distance;
                    if (distance < closest) {
                      closest = distance;
                      closestId = point.thoughtId;
                    }
                  }
                  if (closestId != null) onInspect(closestId);
                },
                child: CustomPaint(
                  painter: _TemperaturePainter(lens: lens),
                  child: Semantics(
                    label:
                        'Temperature glow timeline with '
                        '${_plural(lens.anchors.length, 'anchor reflection')} '
                        'and ${_plural(lens.fogLoops.length, 'fog loop')}.',
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _LegendDot(color: DriftColors.tension, label: 'tense'),
            _LegendDot(color: DriftColors.textSecondary, label: 'neutral'),
            _LegendDot(color: DriftColors.accent, label: 'calm'),
            Text(
              'ring = you set it · halo = vent pulse',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _ReviewedEmotionBreakdown(breakdown: breakdown),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final anchors = _ClusterList(
              title: 'Anchor reflections',
              blurb: 'Steady threads with a grounded glow.',
              emptyText: 'No anchored clusters are gathering right now.',
              icon: Icons.self_improvement_outlined,
              tint: DriftColors.anchor,
              items: [
                for (final anchor in lens.anchors)
                  _ClusterItem(
                    id: anchor.id,
                    label: anchor.label,
                    meta:
                        'avg ${formatTemperatureValue(anchor.avgTemperature)}°'
                        ' · ${_plural(anchor.anchorCount, 'anchor')}'
                        ' · size ${anchor.size}',
                    thoughtIds: anchor.thoughtIds,
                  ),
              ],
              thoughtById: thoughtById,
              onInspect: onInspect,
              keyPrefix: 'anchor',
            );
            final fog = _ClusterList(
              title: 'Fog loops',
              blurb: 'Recurring tension not yet resolved by a decision.',
              emptyText: 'No fog loops are gathering in this window.',
              icon: Icons.cloud_outlined,
              tint: DriftColors.tension,
              items: [
                for (final loop in lens.fogLoops)
                  _ClusterItem(
                    id: loop.id,
                    label: loop.label,
                    meta:
                        'avg ${formatTemperatureValue(loop.avgTemperature)}°'
                        ' · ${loop.tensionCount} tense · size ${loop.size}',
                    thoughtIds: loop.thoughtIds,
                  ),
              ],
              thoughtById: thoughtById,
              onInspect: onInspect,
              keyPrefix: 'fog',
            );
            if (constraints.maxWidth >= 640) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: anchors),
                  const SizedBox(width: 14),
                  Expanded(child: fog),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [anchors, const SizedBox(height: 14), fog],
            );
          },
        ),
        if (lens.unclusteredCount > 0) ...[
          const SizedBox(height: 10),
          Text(
            '${_plural(lens.unclusteredCount, 'unclustered thought')} '
            'drift between these clusters.',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _ReviewedEmotionBreakdown extends StatelessWidget {
  const _ReviewedEmotionBreakdown({required this.breakdown});

  final ReviewedEmotionBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticsLabel = breakdown.isEmpty
        ? 'Reviewed emotion breakdown: no reviewed emotions yet.'
        : 'Reviewed emotion breakdown: ${breakdown.entries.map((entry) => '${entry.label} ${entry.count} of ${breakdown.total}').join(', ')}.';
    return Semantics(
      label: semanticsLabel,
      child: Container(
        key: const ValueKey('temperature-reviewed-emotions'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: DriftColors.surfaceRaised.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DriftColors.outline.withValues(alpha: 0.8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your reviewed emotions', style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              'Only emotions you chose, plus vent pulses. '
              'Unreviewed thoughts stay unlabeled here.',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 132,
                  height: 132,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(132, 132),
                        painter: _ReviewedEmotionRingPainter(
                          entries: breakdown.entries,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${breakdown.total}',
                            style: theme.textTheme.titleLarge,
                          ),
                          Text('reviewed', style: theme.textTheme.labelSmall),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: breakdown.isEmpty
                      ? Text(
                          'Nothing reviewed yet. Review a thought and its '
                          'emotion will appear here — no guesses.',
                          style: theme.textTheme.bodySmall,
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final entry in breakdown.entries) ...[
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _emotionBandColor(entry.band),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      entry.label,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${entry.count} · ${(entry.share * 100).round()}% · '
                                      'avg ${formatTemperatureValue(entry.averageValue)}°',
                                      textAlign: TextAlign.end,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewedEmotionRingPainter extends CustomPainter {
  const _ReviewedEmotionRingPainter({required this.entries});

  final List<ReviewedEmotionShare> entries;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.max(0.0, size.shortestSide / 2 - 8);
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = DriftColors.outline.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round,
    );
    if (entries.isEmpty) return;
    var start = -math.pi / 2;
    for (final entry in entries) {
      final sweep = entry.share * math.pi * 2;
      // Small gap between bands; a single band stays a full ring.
      final arcSweep = entries.length == 1
          ? sweep
          : math.max(0.0, sweep - 0.05);
      canvas.drawArc(
        rect,
        start,
        arcSweep,
        false,
        Paint()
          ..color = _emotionBandColor(entry.band).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 13
          ..strokeCap = StrokeCap.round,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_ReviewedEmotionRingPainter oldDelegate) {
    if (oldDelegate.entries.length != entries.length) return true;
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final old = oldDelegate.entries[index];
      if (entry.band != old.band ||
          entry.count != old.count ||
          entry.share != old.share) {
        return true;
      }
    }
    return false;
  }
}

class _ClusterItem {
  const _ClusterItem({
    required this.id,
    required this.label,
    required this.meta,
    required this.thoughtIds,
  });

  final String id;
  final String label;
  final String meta;
  final List<String> thoughtIds;
}

class _ClusterList extends StatelessWidget {
  const _ClusterList({
    required this.title,
    required this.blurb,
    required this.emptyText,
    required this.icon,
    required this.tint,
    required this.items,
    required this.thoughtById,
    required this.onInspect,
    required this.keyPrefix,
  });

  final String title;
  final String blurb;
  final String emptyText;
  final IconData icon;
  final Color tint;
  final List<_ClusterItem> items;
  final Map<String, Thought> thoughtById;
  final void Function(String thoughtId) onInspect;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DriftColors.surfaceRaised.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DriftColors.outline.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: tint),
              const SizedBox(width: 7),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              Text('${items.length}', style: theme.textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 2),
          Text(blurb, style: theme.textTheme.labelSmall),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text(emptyText, style: theme.textTheme.bodySmall)
          else
            for (final item in items) ...[
              Container(
                key: ValueKey('$keyPrefix-${item.id}'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: DriftColors.surface.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.label, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(item.meta, style: theme.textTheme.labelSmall),
                    const SizedBox(height: 4),
                    for (final thoughtId in item.thoughtIds)
                      if (thoughtById[thoughtId] != null)
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => onInspect(thoughtId),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: stateColor(
                                        thoughtById[thoughtId]!.state,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    thoughtById[thoughtId]!.preview,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _TemperaturePainter extends CustomPainter {
  const _TemperaturePainter({required this.lens});

  final TemperatureLens lens;

  @override
  void paint(Canvas canvas, Size size) {
    final plotWidth = size.width - _tempLeft - _tempRight;
    final plotHeight = size.height - _tempTop - _tempBottom;
    if (plotWidth <= 0 || plotHeight <= 0) return;

    final background = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          DriftColors.accent.withValues(alpha: 0.07),
          DriftColors.surface.withValues(alpha: 0.02),
          DriftColors.tension.withValues(alpha: 0.08),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      background,
    );

    for (final value in const [1.0, 3.0, 5.0]) {
      final y = _tempTop + plotHeight * (1 - (value - 1) / 4);
      canvas.drawLine(
        Offset(_tempLeft, y),
        Offset(size.width - _tempRight, y),
        Paint()
          ..color = DriftColors.outline.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      final label = TextPainter(
        text: TextSpan(
          text: value.round().toString(),
          style: const TextStyle(color: DriftColors.textMuted, fontSize: 9.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(_tempLeft - 8 - label.width, y - label.height / 2),
      );
    }

    // Daily average line.
    if (lens.daily.isNotEmpty) {
      final pointsByDate = <String, List<TemperaturePoint>>{};
      for (final point in lens.points) {
        pointsByDate.putIfAbsent(point.date, () => []).add(point);
      }
      final offsets = <Offset>[];
      for (final daily in lens.daily) {
        final group = pointsByDate[daily.date];
        if (group == null || group.isEmpty) continue;
        final avgDay =
            group.fold<double>(0, (sum, p) => sum + p.day) / group.length;
        final x =
            _tempLeft +
            plotWidth *
                avgDay.clamp(0.0, lens.windowDays.toDouble()) /
                lens.windowDays;
        final y = _tempTop + plotHeight * (1 - (daily.avgTemperature - 1) / 4);
        offsets.add(Offset(x, y));
      }
      if (offsets.length > 1) {
        final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
        for (var index = 1; index < offsets.length; index++) {
          path.lineTo(offsets[index].dx, offsets[index].dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = DriftColors.textSecondary.withValues(alpha: 0.28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }

    for (final point in lens.points) {
      final position = _temperatureOffset(point, lens, size);
      final color = temperatureColor(point.value);
      final glow = point.glow;
      final halo = (5.5 + glow * 2.0 + point.ventBoost * 7.0)
          .clamp(8.0, 26.0)
          .toDouble();
      canvas.drawCircle(
        position,
        halo,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: (0.20 + glow * 0.08).clamp(0.0, 0.7)),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: position, radius: halo)),
      );
      final core = 3.2 + glow * 0.72;
      canvas.drawCircle(
        position,
        core,
        Paint()
          ..shader = RadialGradient(
            colors: [Color.lerp(color, Colors.white, 0.55)!, color],
          ).createShader(Rect.fromCircle(center: position, radius: core)),
      );
      if (point.ventBoost > 0) {
        canvas.drawCircle(
          position,
          core + 3.0 + point.ventBoost * 2.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = DriftColors.warm.withValues(alpha: 0.65),
        );
      }
      if (point.source == 'user') {
        canvas.drawCircle(
          position,
          core + 2.6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..color = DriftColors.textPrimary.withValues(alpha: 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TemperaturePainter oldDelegate) =>
      oldDelegate.lens != lens;
}
