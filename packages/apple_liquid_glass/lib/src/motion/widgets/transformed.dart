import 'package:apple_liquid_glass/src/motion/animation/rect.dart';
import 'package:apple_liquid_glass/src/motion/animation/source_geometry.dart';
import 'package:flutter/rendering.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show RectVelocity;

/// A [SourceGeometry] in the coordinates of a transform.
extension SourceGeometryTransform on SourceGeometry {
  /// This geometry in the coordinates [transform] maps it to: its rect as
  /// [MatrixUtils.transformRect] maps it, its velocity as
  /// [RectVelocityTransform.transformed] does, its corners as they are.
  SourceGeometry transformed(Matrix4 transform) => SourceGeometry(
    rect: MatrixUtils.transformRect(transform, rect),
    borderRadius: borderRadius,
    velocity: velocity.transformed(transform),
  );
}

/// A [RectVelocity] in the coordinates of a transform.
extension RectVelocityTransform on RectVelocity {
  /// This velocity in the coordinates [transform] maps it to: the center's
  /// as the transform turns and scales a direction, the size's as it scales
  /// each axis. Exact under the translations, scales and turns of a box; a
  /// perspective is read at the origin.
  RectVelocity transformed(Matrix4 transform) {
    if (this == RectVelocity.zero) return this;
    Offset along(Offset direction) => PointerEvent.transformDeltaViaPositions(
      untransformedEndPosition: direction,
      untransformedDelta: direction,
      transform: transform,
    );
    return RectVelocity(
      center: along(center),
      size: Size(
        size.width * along(const Offset(1, 0)).distance,
        size.height * along(const Offset(0, 1)).distance,
      ),
    );
  }
}
