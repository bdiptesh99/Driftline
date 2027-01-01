import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../domain/edge.dart';
import '../../domain/lens_models.dart';
import '../../lenses/headspace_projection.dart';

String _plural(int count, String word) =>
    '$count $word${count == 1 ? '' : 's'}';

class HeadspaceView extends StatefulWidget {
  const HeadspaceView({
    super.key,
    required this.lens,
    required this.focusedClusterId,
    required this.onFocusCluster,
    required this.onInspect,
  });

  final HeadspaceLens lens;
  final String? focusedClusterId;
  final void Function(String clusterId) onFocusCluster;
  final void Function(String thoughtId) onInspect;

  @override
  State<HeadspaceView> createState() => _HeadspaceViewState();
}

class _HeadspaceViewState extends State<HeadspaceView> {
  static const double _minZoom = 0.65;
  static const double _maxZoom = 2.4;

  double _yaw = -0.42;
  double _pitch = 0.26;
  double _zoom = 1.0;
  double _zoomAtScaleStart = 1.0;

  void _resetView() {
    setState(() {
      _yaw = -0.42;
      _pitch = 0.26;
      _zoom = 1.0;
    });
  }

  void _handleTapUp(TapUpDetails details, Size size) {
    final hit = hitTestHeadspace(
      lens: widget.lens,
      size: size,
      yaw: _yaw,
      pitch: _pitch,
      zoom: _zoom,
      tap: details.localPosition,
    );
    if (hit == null) {
      if (widget.focusedClusterId != null) {
        widget.onFocusCluster(widget.focusedClusterId!);
      }
      return;
    }
    if (widget.focusedClusterId != null) {
      HeadspacePoint? point;
      for (final candidate in widget.lens.points) {
        if (candidate.thoughtId == hit) {
          point = candidate;
          break;
        }
      }
      if (point != null && point.clusterId != widget.focusedClusterId) {
        widget.onFocusCluster(widget.focusedClusterId!);
        return;
      }
    }
    widget.onInspect(hit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lens = widget.lens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            QuietPill(
              label:
                  '${_plural(lens.totalThoughts, 'bubble')} · '
                  '${lens.windowDays}d',
              icon: Icons.bubble_chart_outlined,
            ),
            QuietPill(
              label: _plural(lens.clusters.length, 'cluster'),
              color: DriftColors.accent,
              icon: Icons.grain,
            ),
            QuietPill(
              label: _plural(lens.bridges.length, 'bridge'),
              color: DriftColors.spark,
              icon: Icons.link,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: const ValueKey('headspace-focus-all'),
                  label: const Text('All'),
                  selected: widget.focusedClusterId == null,
                  onSelected: (_) {
                    if (widget.focusedClusterId != null) {
                      widget.onFocusCluster(widget.focusedClusterId!);
                    }
                  },
                ),
              ),
              for (final cluster in lens.clusters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: ValueKey('headspace-focus-${cluster.id}'),
                    label: Text('${cluster.label} · ${cluster.size}'),
                    selected: widget.focusedClusterId == cluster.id,
                    onSelected: (_) => widget.onFocusCluster(cluster.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = width < 540 ? 300.0 : 380.0;
            final size = Size(width, height);
            return SizedBox(
              width: width,
              height: height,
              child: Listener(
                onPointerSignal: (event) {
                  if (event is PointerScrollEvent) {
                    final factor = event.scrollDelta.dy > 0 ? 0.92 : 1.08;
                    setState(() {
                      _zoom = (_zoom * factor)
                          .clamp(_minZoom, _maxZoom)
                          .toDouble();
                    });
                  }
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: GestureDetector(
                    key: const ValueKey('headspace-canvas'),
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) => _handleTapUp(details, size),
                    onScaleStart: (_) {
                      _zoomAtScaleStart = _zoom;
                    },
                    onScaleUpdate: (details) {
                      setState(() {
                        _yaw += details.focalPointDelta.dx * 0.007;
                        _pitch = (_pitch + details.focalPointDelta.dy * 0.005)
                            .clamp(-1.25, 1.25)
                            .toDouble();
                        if (details.pointerCount > 1) {
                          _zoom = (_zoomAtScaleStart * details.scale)
                              .clamp(_minZoom, _maxZoom)
                              .toDouble();
                        }
                      });
                    },
                    child: CustomPaint(
                      painter: _HeadspacePainter(
                        lens: lens,
                        yaw: _yaw,
                        pitch: _pitch,
                        zoom: _zoom,
                        focusedClusterId: widget.focusedClusterId,
                      ),
                      child: Semantics(
                        label:
                            'Headspace 3D bubble clusters with '
                            '${_plural(lens.points.length, 'bubble')} and '
                            '${_plural(lens.bridges.length, 'bridge')}. '
                            'Drag to orbit, scroll or pinch to zoom.',
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Drag to orbit · scroll or pinch to zoom · tap a bubble to '
                'inspect quietly.',
                style: theme.textTheme.labelSmall,
              ),
            ),
            TextButton.icon(
              key: const ValueKey('headspace-reset'),
              onPressed: _resetView,
              icon: const Icon(Icons.refresh, size: 15),
              label: const Text('Reset view'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: theme.textTheme.labelSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: const [
            _LegendItem(color: DriftColors.spark, label: 'spark'),
            _LegendItem(color: DriftColors.tension, label: 'tension'),
            _LegendItem(color: DriftColors.anchor, label: 'anchor'),
            _LegendItem(color: DriftColors.decision, label: 'decision'),
            _LegendItem(color: Color(0xFF8A9BA3), label: 'unreviewed'),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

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

/// Centers a cluster label on its projected centroid, clamped inside canvas.
Offset headspaceLabelOffset({
  required Offset centroid,
  required Size labelSize,
  required Size canvasSize,
}) {
  final maxX = math.max(4.0, canvasSize.width - labelSize.width - 4.0);
  final maxY = math.max(4.0, canvasSize.height - labelSize.height - 4.0);
  return Offset(
    (centroid.dx - labelSize.width / 2).clamp(4.0, maxX).toDouble(),
    (centroid.dy - labelSize.height / 2).clamp(4.0, maxY).toDouble(),
  );
}

class _HeadspacePainter extends CustomPainter {
  const _HeadspacePainter({
    required this.lens,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.focusedClusterId,
  });

  final HeadspaceLens lens;
  final double yaw;
  final double pitch;
  final double zoom;
  final String? focusedClusterId;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft deep-space backdrop.
    final background = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.3),
        radius: 1.0,
        colors: [
          const Color(0xFF16262E),
          const Color(0xFF0C151A),
          DriftColors.ink,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, background);

    final projection = projectHeadspace(
      lens: lens,
      size: size,
      yaw: yaw,
      pitch: pitch,
      zoom: zoom,
    );
    final bubbleById = {
      for (final bubble in projection.bubbles) bubble.thoughtId: bubble,
    };
    final pointById = {for (final point in lens.points) point.thoughtId: point};

    bool dimmedForFocus(HeadspacePoint point) =>
        focusedClusterId != null && point.clusterId != focusedClusterId;

    // Bridges under bubbles.
    for (final bridge in lens.bridges) {
      final fromBubble = bubbleById[bridge.fromThoughtId];
      final toBubble = bubbleById[bridge.toThoughtId];
      final fromPoint = pointById[bridge.fromThoughtId];
      final toPoint = pointById[bridge.toThoughtId];
      if (fromBubble == null ||
          toBubble == null ||
          fromPoint == null ||
          toPoint == null) {
        continue;
      }
      final bothDimmed = dimmedForFocus(fromPoint) && dimmedForFocus(toPoint);
      final oneDimmed = dimmedForFocus(fromPoint) || dimmedForFocus(toPoint);
      final alpha = bothDimmed
          ? 0.14
          : oneDimmed
          ? 0.34
          : bridge.status == EdgeStatus.suggested
          ? 0.58
          : 0.78;
      final color = edgeColor(bridge.kind).withValues(alpha: alpha);
      final start = Offset(fromBubble.x, fromBubble.y);
      final end = Offset(toBubble.x, toBubble.y);
      final delta = end - start;
      final distance = delta.distance;
      if (distance < 0.5) continue;
      final normal = Offset(-delta.dy / distance, delta.dx / distance);
      final arc =
          math.min(28.0, distance * 0.18) * (start.dy <= end.dy ? -1.0 : 1.0);
      final control = Offset(
        (start.dx + end.dx) / 2 + normal.dx * arc,
        (start.dy + end.dy) / 2 + normal.dy * arc,
      );
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = bridge.status == EdgeStatus.suggested ? 1.1 : 1.7;
      if (bridge.status == EdgeStatus.suggested) {
        _drawDashedCurve(canvas, start, control, end, paint);
      } else {
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
        canvas.drawPath(path, paint);
      }
    }

    // Depth-sort far to near.
    final sorted = [...lens.points]
      ..sort((a, b) {
        final aDepth = bubbleById[a.thoughtId]?.depth ?? 0;
        final bDepth = bubbleById[b.thoughtId]?.depth ?? 0;
        final byDepth = aDepth.compareTo(bDepth);
        if (byDepth != 0) return byDepth;
        return a.thoughtId.compareTo(b.thoughtId);
      });
    for (final point in sorted) {
      final bubble = bubbleById[point.thoughtId];
      if (bubble == null) continue;
      final radius = projectedBubbleRadius(
        baseRadius: projection.baseRadius,
        size: point.size,
        scale: bubble.scale,
        zoom: zoom,
      );
      if (radius <= 0.2) continue;
      final dimmed = dimmedForFocus(point);
      final unreviewed = !point.isReviewed;
      // Unreviewed bubbles are soft, neutral and translucent: no state
      // colour, faint glow, and no settled marker until the user reviews
      // them. Reviewed bubbles use the user-chosen state when present.
      final alpha = (dimmed ? 0.18 : 1.0) * (unreviewed ? 0.55 : 1.0);
      final color = unreviewed
          ? const Color(0xFF8A9BA3)
          : stateColor(
              point.isReviewed && point.userState != null
                  ? point.userState!
                  : point.state,
            );
      final center = Offset(bubble.x, bubble.y);

      // Outer glow.
      final glowRadius = radius * (2.0 + point.recency * 0.7);
      canvas.drawCircle(
        center,
        glowRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: (unreviewed ? 0.10 : 0.28) * alpha),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
      );

      // Glossy sphere.
      final fill = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.36),
          radius: 0.95,
          colors: [
            Color.lerp(
              color,
              Colors.white,
              unreviewed ? 0.22 : 0.55,
            )!.withValues(alpha: 0.94 * alpha),
            color.withValues(alpha: 0.88 * alpha),
            Color.lerp(
              color,
              DriftColors.ink,
              0.45,
            )!.withValues(alpha: 0.85 * alpha),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, fill);

      // Rim.
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = Colors.white.withValues(alpha: 0.24 * alpha),
      );

      if (point.ventMode != 'none') {
        canvas.drawCircle(
          center,
          radius + 2.2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = DriftColors.warm.withValues(alpha: 0.5 * alpha),
        );
      }
      if (point.settled && point.isReviewed) {
        canvas.drawCircle(
          center,
          radius * 0.36,
          Paint()
            ..style = PaintingStyle.fill
            ..color = Colors.white.withValues(alpha: 0.28 * alpha),
        );
      }
    }

    // Cluster labels near each cluster centroid.
    if (focusedClusterId == null) {
      for (final cluster in lens.clusters) {
        final members = [
          for (final point in lens.points)
            if (point.clusterId == cluster.id) bubbleById[point.thoughtId],
        ].whereType<ProjectedBubble>().toList();
        if (members.isEmpty) continue;
        var x = 0.0;
        var y = 0.0;
        var depth = 0.0;
        for (final bubble in members) {
          x += bubble.x;
          y += bubble.y;
          depth += bubble.depth;
        }
        final count = members.length;
        final centroid = Offset(x / count, y / count);
        final label = TextPainter(
          text: TextSpan(
            text: cluster.label,
            style: TextStyle(
              color: DriftColors.textPrimary.withValues(alpha: 0.72),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final normalizedDepth = (depth / count).clamp(-1.0, 1.0);
        final opacity = lerpDouble(0.35, 0.9, (normalizedDepth + 1) / 2) ?? 0.7;
        final offset = headspaceLabelOffset(
          centroid: centroid,
          labelSize: Size(label.width, label.height),
          canvasSize: size,
        );
        canvas.saveLayer(
          Offset.zero & size,
          Paint()..color = Colors.white.withValues(alpha: opacity),
        );
        label.paint(canvas, offset);
        canvas.restore();
      }
    }
  }

  void _drawDashedCurve(
    Canvas canvas,
    Offset start,
    Offset control,
    Offset end,
    Paint paint,
  ) {
    Offset pointAt(double t) {
      final inverse = 1 - t;
      return Offset(
        inverse * inverse * start.dx +
            2 * inverse * t * control.dx +
            t * t * end.dx,
        inverse * inverse * start.dy +
            2 * inverse * t * control.dy +
            t * t * end.dy,
      );
    }

    const segments = 26;
    for (var index = 0; index < segments; index += 2) {
      final dashStart = pointAt(index / segments);
      final dashEnd = pointAt((index + 1) / segments);
      canvas.drawLine(dashStart, dashEnd, paint);
    }
  }

  @override
  bool shouldRepaint(_HeadspacePainter oldDelegate) {
    return oldDelegate.lens != lens ||
        oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.zoom != zoom ||
        oldDelegate.focusedClusterId != focusedClusterId;
  }
}
