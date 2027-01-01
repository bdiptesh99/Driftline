import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../domain/edge.dart';
import '../../domain/lens_models.dart';
import '../../domain/thought.dart';
import '../../lenses/trajectory_lens.dart';

String _plural(int count, String word) =>
    '$count $word${count == 1 ? '' : 's'}';

class _TrajectoryGeometry {
  _TrajectoryGeometry({
    required this.left,
    required this.right,
    required this.top,
    required this.bottom,
    required this.positions,
    required this.lanes,
  });

  final double left;
  final double right;
  final double top;
  final double bottom;
  final Map<String, Offset> positions;
  final List<double> lanes;

  double get plotWidth => math.max(0, right - left);

  double xForDay(double day, int windowDays) {
    final fraction = day.clamp(0.0, windowDays.toDouble()) / windowDays;
    return left + plotWidth * fraction;
  }
}

_TrajectoryGeometry _layoutTrajectory(
  TrajectoryLens lens,
  Size size, {
  double left = 94,
  double right = 18,
  double top = 16,
  double bottom = 24,
}) {
  final lanes = <double>[];
  final positions = <String, Offset>{};
  final threadCount = math.max(1, lens.threads.length);
  final plotHeight = math.max(1.0, size.height - top - bottom);
  final rowHeight = plotHeight / threadCount;
  final plotWidth = math.max(1.0, size.width - left - right);
  for (var index = 0; index < lens.threads.length; index++) {
    final laneY = top + rowHeight * (index + 0.5);
    lanes.add(laneY);
    for (final point in lens.threads[index].points) {
      final fraction =
          point.day.clamp(0.0, lens.windowDays.toDouble()) / lens.windowDays;
      positions[point.thoughtId] = Offset(left + plotWidth * fraction, laneY);
    }
  }
  return _TrajectoryGeometry(
    left: left,
    right: right,
    top: top,
    bottom: bottom,
    positions: positions,
    lanes: lanes,
  );
}

bool _isReviewedThought(Thought thought) =>
    thought.reviewStatus == ReviewStatus.reviewed;

class TrajectoryView extends StatelessWidget {
  const TrajectoryView({
    super.key,
    required this.lens,
    required this.thoughts,
    required this.onInspect,
  });

  final TrajectoryLens lens;
  final List<Thought> thoughts;
  final void Function(String thoughtId) onInspect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thoughtById = {for (final thought in thoughts) thought.id: thought};
    final edgeById = {for (final edge in lens.edges) edge.id: edge};
    bool bothReviewed(TrajectoryEdge edge) {
      final from = thoughtById[edge.fromThoughtId];
      final to = thoughtById[edge.toThoughtId];
      return from != null &&
          to != null &&
          _isReviewedThought(from) &&
          _isReviewedThought(to);
    }

    final visibleEdges = lens.edges.where(bothReviewed).toList();
    final reviewedDecisions = lens.decisions
        .where(
          (decision) =>
              decision.isReviewed ||
              thoughtById[decision.thoughtId]?.reviewStatus ==
                  ReviewStatus.reviewed,
        )
        .toList();
    final merges = lens.events
        .where(
          (event) =>
              event.type == 'merge' &&
              event.edgeId != null &&
              edgeById[event.edgeId] != null &&
              bothReviewed(edgeById[event.edgeId]!),
        )
        .toList();
    final reviewedIds = <String>{
      for (final thread in lens.threads)
        for (final point in thread.points)
          if (point.isReviewed) point.thoughtId,
      for (final thought in thoughts)
        if (thought.reviewStatus == ReviewStatus.reviewed) thought.id,
    };
    final lookbackEvents = lens.events
        .where(
          (event) =>
              event.type == lookbackFadedEventType ||
              event.type == lookbackResolvedEventType,
        )
        .toList();
    final height = (lens.threads.length * 42.0 + 70)
        .clamp(190.0, 420.0)
        .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            QuietPill(
              label:
                  '${_plural(lens.totalThoughts, 'thought')} · '
                  '${lens.windowDays}d',
              icon: Icons.timeline,
            ),
            QuietPill(
              label: _plural(lens.threads.length, 'thread'),
              color: DriftColors.anchor,
              icon: Icons.view_stream_outlined,
            ),
            QuietPill(
              label: _plural(visibleEdges.length, 'active link'),
              color: DriftColors.spark,
              icon: Icons.link,
            ),
            QuietPill(
              label: _plural(reviewedDecisions.length, 'decision'),
              color: DriftColors.decision,
              icon: Icons.diamond_outlined,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (lens.threads.isEmpty)
          const _EmptyLensNote(
            text:
                'No thoughts in the last 30 days yet. Capture one to start a '
                'trajectory.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, height);
              return SizedBox(
                height: size.height,
                width: double.infinity,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    final geometry = _layoutTrajectory(lens, size);
                    String? closestId;
                    var closest = 16.0;
                    for (final entry in geometry.positions.entries) {
                      final distance =
                          (entry.value - details.localPosition).distance;
                      if (distance < closest) {
                        closest = distance;
                        closestId = entry.key;
                      }
                    }
                    if (closestId != null) onInspect(closestId);
                  },
                  child: CustomPaint(
                    painter: _TrajectoryPainter(
                      lens: lens,
                      reviewedIds: reviewedIds,
                    ),
                    child: Semantics(
                      label:
                          'Trajectory timeline with '
                          '${_plural(lens.threads.length, 'thread')}, '
                          '${_plural(visibleEdges.length, 'link')}, and '
                          '${_plural(reviewedDecisions.length, 'decision')}.',
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final kind in EdgeKind.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 14, height: 2, color: edgeColor(kind)),
                  const SizedBox(width: 5),
                  Text(kind.label, style: theme.textTheme.labelSmall),
                ],
              ),
            Text(
              'solid = accepted · dotted = suggested · ring = released pulse',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
        if (lookbackEvents.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Lookback markers: hollow = faded · calm ring = resolved',
            key: const ValueKey('trajectory-lookback-legend'),
            style: theme.textTheme.labelSmall,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Left to right across the last 30 days. Tap any point to inspect it '
          'quietly.',
          style: theme.textTheme.labelSmall,
        ),
        if (merges.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Thread crossings', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          for (final event in merges)
            () {
              final edge = event.edgeId == null ? null : edgeById[event.edgeId];
              final fromThought = edge == null
                  ? null
                  : thoughtById[edge.fromThoughtId];
              final toThought = edge == null
                  ? null
                  : thoughtById[edge.toThoughtId];
              final kind = edge?.kind ?? event.kind;
              final detail = fromThought == null
                  ? event.label
                  : toThought == null
                  ? '${kind!.label} across threads · ${fromThought.preview}'
                  : '${kind!.label} across threads · '
                        '${fromThought.preview} → ${toThought.preview}';
              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: fromThought == null
                    ? null
                    : () => onInspect(fromThought.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: kind == null
                              ? DriftColors.textSecondary
                              : edgeColor(kind),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Day ${event.day.round()}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              );
            }(),
        ],
        if (reviewedDecisions.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Decisions', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          for (final decision in reviewedDecisions)
            if (thoughtById[decision.thoughtId] != null)
              InkWell(
                key: ValueKey('trajectory-decision-${decision.thoughtId}'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => onInspect(decision.thoughtId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Icon(
                          Icons.diamond,
                          size: 10,
                          color: DriftColors.decision,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          thoughtById[decision.thoughtId]!.preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: DriftColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        thoughtById[decision.thoughtId]?.reviewStatus ==
                                ReviewStatus.reviewed
                            ? 'Day ${decision.day.round()} · yours'
                            : 'Day ${decision.day.round()}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
        ],
        if (reviewedDecisions.isEmpty && merges.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'No decisions or cross-thread links yet — threads are still '
              'gathering.',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _TrajectoryPainter extends CustomPainter {
  const _TrajectoryPainter({required this.lens, required this.reviewedIds});

  final TrajectoryLens lens;
  final Set<String> reviewedIds;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = _layoutTrajectory(lens, size);
    bool reviewed(String thoughtId) => reviewedIds.contains(thoughtId);
    final fadedThoughtIds = <String>{};
    final fadedThreadIds = <String>{};
    final resolvedThoughtIds = <String>{};
    final resolvedThreadIds = <String>{};
    for (final event in lens.events) {
      final faded = event.type == lookbackFadedEventType;
      final resolved = event.type == lookbackResolvedEventType;
      if (!faded && !resolved) continue;
      final thoughtId = event.thoughtId;
      final threadId = event.threadId;
      if (faded) {
        if (thoughtId != null) {
          fadedThoughtIds.add(thoughtId);
        } else if (threadId != null) {
          fadedThreadIds.add(threadId);
        }
      } else {
        if (thoughtId != null) {
          resolvedThoughtIds.add(thoughtId);
        } else if (threadId != null) {
          resolvedThreadIds.add(threadId);
        }
      }
    }
    const left = 94.0;
    const right = 18.0;
    const top = 16.0;
    const bottom = 24.0;
    final width = size.width - left - right;

    final gridPaint = Paint()
      ..color = DriftColors.outline.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    for (final day in const [0, 10, 20, 30]) {
      final x = left + width * (day / lens.windowDays);
      canvas.drawLine(
        Offset(x, top - 4),
        Offset(x, size.height - bottom),
        gridPaint,
      );
      final label = TextPainter(
        text: TextSpan(
          text: 'd$day',
          style: const TextStyle(color: DriftColors.textMuted, fontSize: 9.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final labelX = (x - label.width / 2)
          .clamp(
            left - 30,
            math.max(left - 30, size.width - right - label.width),
          )
          .toDouble();
      label.paint(canvas, Offset(labelX, size.height - bottom + 6));
    }

    for (var index = 0; index < lens.threads.length; index++) {
      final laneY = geometry.lanes[index];
      final thread = lens.threads[index];
      canvas.drawLine(
        Offset(left, laneY),
        Offset(size.width - right, laneY),
        Paint()
          ..color = DriftColors.outline.withValues(alpha: 0.45)
          ..strokeWidth = 1,
      );
      final label = TextPainter(
        text: TextSpan(
          text: thread.label,
          style: const TextStyle(
            color: DriftColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textAlign: TextAlign.right,
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: left - 16);
      label.paint(
        canvas,
        Offset(left - 10 - label.width, laneY - label.height / 2),
      );

      // Faint span of this thread.
      if (thread.points.isNotEmpty) {
        final startX = geometry.xForDay(thread.startDay, lens.windowDays);
        final endX = geometry.xForDay(thread.endDay, lens.windowDays);
        canvas.drawLine(
          Offset(startX, laneY),
          Offset(endX, laneY),
          Paint()
            ..color = DriftColors.textMuted.withValues(alpha: 0.22)
            ..strokeWidth = 2,
        );
      }
    }

    // Lookback check-in markers on the thread lanes.
    final threadIndexById = <String, int>{
      for (var index = 0; index < lens.threads.length; index++)
        lens.threads[index].id: index,
    };
    for (final event in lens.events) {
      final faded = event.type == lookbackFadedEventType;
      final resolved = event.type == lookbackResolvedEventType;
      if (!faded && !resolved) continue;
      final threadIndex = threadIndexById[event.threadId];
      if (threadIndex == null) continue;
      final x = geometry.xForDay(event.day, lens.windowDays);
      final y = geometry.lanes[threadIndex];
      final color = faded ? DriftColors.textMuted : DriftColors.anchor;
      canvas.drawLine(
        Offset(x, y - 8),
        Offset(x, y + 8),
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..strokeWidth = 1.1,
      );
      if (faded) {
        canvas.drawCircle(
          Offset(x, y),
          3.4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = color.withValues(alpha: 0.85),
        );
      } else {
        canvas.drawCircle(
          Offset(x, y),
          5.8,
          Paint()..color = color.withValues(alpha: 0.24),
        );
        final path = Path()
          ..moveTo(x, y - 3.7)
          ..lineTo(x + 3.7, y)
          ..lineTo(x, y + 3.7)
          ..lineTo(x - 3.7, y)
          ..close();
        canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9));
      }
    }

    // Links under points. Hide inferred edges until both ends are reviewed.
    for (final edge in lens.edges) {
      if (!reviewed(edge.fromThoughtId) || !reviewed(edge.toThoughtId)) {
        continue;
      }
      final from = geometry.positions[edge.fromThoughtId];
      final to = geometry.positions[edge.toThoughtId];
      if (from == null || to == null) continue;
      final color = edgeColor(edge.kind);
      final suggested = edge.status == EdgeStatus.suggested;
      final opacity = suggested ? 0.32 : 0.66;
      final control = _controlPoint(from, to);
      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = suggested ? 1.1 : 1.7
        ..strokeCap = StrokeCap.round;
      if (suggested) {
        _drawDashedCurve(canvas, from, control, to, paint);
      } else {
        final path = Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
        canvas.drawPath(path, paint);
      }
    }

    // Points on top.
    for (final thread in lens.threads) {
      for (final point in thread.points) {
        final position = geometry.positions[point.thoughtId];
        if (position == null) continue;
        if (point.isVent) {
          // Released pulses render as subtle textless warm rings.
          canvas.drawCircle(
            position,
            9,
            Paint()..color = DriftColors.warm.withValues(alpha: 0.14),
          );
          canvas.drawCircle(
            position,
            5.4,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = DriftColors.warm.withValues(alpha: 0.85),
          );
          canvas.drawCircle(
            position,
            1.7,
            Paint()..color = DriftColors.warm.withValues(alpha: 0.9),
          );
        } else if (!reviewed(point.thoughtId)) {
          // Unreviewed: soft neutral/translucent dot, no state colour
          // or shape until the thought is reviewed.
          canvas.drawCircle(
            position,
            9,
            Paint()..color = DriftColors.textMuted.withValues(alpha: 0.16),
          );
          canvas.drawCircle(
            position,
            4.8,
            Paint()
              ..color = DriftColors.textMuted.withValues(alpha: 0.55)
              ..style = PaintingStyle.fill,
          );
        } else {
          final color = stateColor(point.state);
          final glow = Paint()..color = color.withValues(alpha: 0.22);
          canvas.drawCircle(
            position,
            point.state == ThoughtState.decision ? 12 : 9,
            glow,
          );
          final fill = Paint()..color = color;
          if (point.state == ThoughtState.decision) {
            final path = Path()
              ..moveTo(position.dx, position.dy - 6.2)
              ..lineTo(position.dx + 6.2, position.dy)
              ..lineTo(position.dx, position.dy + 6.2)
              ..lineTo(position.dx - 6.2, position.dy)
              ..close();
            canvas.drawPath(path, fill);
          } else {
            canvas.drawCircle(position, 4.8, fill);
          }
          if (reviewedIds.contains(point.thoughtId)) {
            canvas.drawCircle(
              position,
              point.state == ThoughtState.decision ? 8.6 : 7.4,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = DriftColors.textPrimary.withValues(alpha: 0.8),
            );
          }
        }

        final faded =
            fadedThoughtIds.contains(point.thoughtId) ||
            fadedThreadIds.contains(thread.id);
        final resolved =
            !faded &&
            (resolvedThoughtIds.contains(point.thoughtId) ||
                resolvedThreadIds.contains(thread.id));
        if (faded) {
          canvas.drawCircle(
            position,
            11.5,
            Paint()..color = DriftColors.surface.withValues(alpha: 0.42),
          );
          canvas.drawCircle(
            position,
            8.4,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1
              ..color = DriftColors.textMuted.withValues(alpha: 0.58),
          );
        } else if (resolved) {
          canvas.drawCircle(
            position,
            11,
            Paint()..color = DriftColors.anchor.withValues(alpha: 0.22),
          );
          canvas.drawCircle(
            position,
            8.4,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3
              ..color = DriftColors.anchor.withValues(alpha: 0.82),
          );
        }
      }
    }
  }

  Offset _controlPoint(Offset from, Offset to) {
    final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
    final lift = 18 + (to.dy - from.dy).abs() * 0.12;
    return Offset(mid.dx, math.min(from.dy, to.dy) - lift);
  }

  void _drawDashedCurve(
    Canvas canvas,
    Offset start,
    Offset control,
    Offset end,
    Paint paint,
  ) {
    const segments = 28;
    Offset? previous;
    for (var index = 0; index <= segments; index++) {
      final t = index / segments;
      final inverse = 1 - t;
      final point = Offset(
        inverse * inverse * start.dx +
            2 * inverse * t * control.dx +
            t * t * end.dx,
        inverse * inverse * start.dy +
            2 * inverse * t * control.dy +
            t * t * end.dy,
      );
      if (previous != null && index.isEven) {
        canvas.drawLine(previous, point, paint);
      }
      previous = point;
    }
  }

  @override
  bool shouldRepaint(_TrajectoryPainter oldDelegate) =>
      oldDelegate.lens != lens ||
      oldDelegate.reviewedIds.length != reviewedIds.length ||
      !oldDelegate.reviewedIds.containsAll(reviewedIds);
}

class _EmptyLensNote extends StatelessWidget {
  const _EmptyLensNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      padding: const EdgeInsets.all(18),
      color: DriftColors.surfaceRaised.withValues(alpha: 0.4),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
