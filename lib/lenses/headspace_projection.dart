import 'dart:math' as math;
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' as vm;

import '../domain/lens_models.dart';

class ProjectedBubble {
  const ProjectedBubble({
    required this.thoughtId,
    required this.x,
    required this.y,
    required this.depth,
    required this.scale,
  });

  final String thoughtId;
  final double x;
  final double y;

  /// Rotated z in world space; larger means closer to the viewer.
  final double depth;
  final double scale;
}

class HeadspaceProjection {
  const HeadspaceProjection({required this.bubbles, required this.baseRadius});

  final List<ProjectedBubble> bubbles;
  final double baseRadius;

  ProjectedBubble? bubbleFor(String thoughtId) {
    for (final bubble in bubbles) {
      if (bubble.thoughtId == thoughtId) return bubble;
    }
    return null;
  }
}

/// Projects Headspace points with a lightweight Matrix4 perspective camera.
///
/// Shared by the CustomPainter and tap hit-testing so painting and raycasting
/// always agree.
HeadspaceProjection projectHeadspace({
  required HeadspaceLens lens,
  required Size size,
  required double yaw,
  required double pitch,
  required double zoom,
}) {
  final rotation = vm.Matrix4.identity()
    ..rotateX(pitch)
    ..rotateY(yaw);
  final center = Offset(size.width / 2, size.height / 2);
  final baseRadius = math.min(size.width, size.height) * 0.33;
  const cameraDistance = 3.2;
  final bubbles = <ProjectedBubble>[];
  for (final point in lens.points) {
    final rotated = rotation.transformed3(
      vm.Vector3(point.x, point.y, point.z),
    );
    final scale = cameraDistance / (cameraDistance - rotated.z);
    bubbles.add(
      ProjectedBubble(
        thoughtId: point.thoughtId,
        x: center.dx + rotated.x * baseRadius * scale * zoom,
        y: center.dy - rotated.y * baseRadius * scale * zoom,
        depth: rotated.z,
        scale: scale,
      ),
    );
  }
  return HeadspaceProjection(bubbles: bubbles, baseRadius: baseRadius);
}

double projectedBubbleRadius({
  required double baseRadius,
  required double size,
  required double scale,
  required double zoom,
}) {
  return baseRadius * 0.095 * math.sqrt(size) * scale * zoom;
}

/// Raycast-style tap pick: chooses the closest-to-camera bubble under [tap].
String? hitTestHeadspace({
  required HeadspaceLens lens,
  required Size size,
  required double yaw,
  required double pitch,
  required double zoom,
  required Offset tap,
}) {
  final projection = projectHeadspace(
    lens: lens,
    size: size,
    yaw: yaw,
    pitch: pitch,
    zoom: zoom,
  );
  final points = {for (final point in lens.points) point.thoughtId: point};
  String? bestId;
  var bestDepth = double.negativeInfinity;
  var bestDistance = double.infinity;
  for (final bubble in projection.bubbles) {
    final point = points[bubble.thoughtId];
    if (point == null) continue;
    final radius =
        projectedBubbleRadius(
          baseRadius: projection.baseRadius,
          size: point.size,
          scale: bubble.scale,
          zoom: zoom,
        ) +
        6;
    final distance = (Offset(bubble.x, bubble.y) - tap).distance;
    if (distance > radius) continue;
    if (bubble.depth > bestDepth ||
        (bubble.depth == bestDepth && distance < bestDistance)) {
      bestId = bubble.thoughtId;
      bestDepth = bubble.depth;
      bestDistance = distance;
    }
  }
  return bestId;
}
