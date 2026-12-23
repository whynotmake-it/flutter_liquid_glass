import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/rendering/ancestor_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/held_clips.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:meta/meta.dart';

/// Transform from [owner]'s local coordinates to the logical coordinates of
/// the render pass its image filters run in, plus [translation], retained
/// compositor motion applied below [owner].
///
/// Filter fragment coordinates are local to the innermost enclosing pass,
/// which begins at [passOrigin] on the screen ([passOriginAround]).
@internal
Matrix4 filterPassTransform(
  TransformTrackingRenderObjectMixin owner, {
  required Offset passOrigin,
  required Offset translation,
}) {
  final transform = owner.transformToScreen();
  if (passOrigin != Offset.zero) {
    transform.leftTranslateByDouble(-passOrigin.dx, -passOrigin.dy, 0, 1);
  }
  if (translation != Offset.zero) {
    transform.multiply(
      Matrix4.translationValues(translation.dx, translation.dy, 0),
    );
  }
  return transform;
}

/// Where on the screen, in logical pixels, the pass begins that a backdrop
/// read of [layer] runs in: at the corner of the screen, or of the pass the
/// nearest layer above that draws its children in one opens.
///
/// An image filter above may have the engine begin its pass earlier, by as
/// much as it spreads what it filters: glass that reads the backdrop in one
/// draws up to that far off.
@internal
Offset passOriginAround(Layer layer, double devicePixelRatio) {
  for (var above = layer.parent; above != null; above = above.parent) {
    if (opensPass(above)) return passOriginIn(above, devicePixelRatio);
  }
  return Offset.zero;
}

/// Where on the screen, in logical pixels, the pass begins that [pass] draws
/// its children in: Impeller bounds it by the screen and the clips around it,
/// rounded out to device pixels.
@internal
Offset passOriginIn(ContainerLayer pass, double devicePixelRatio) {
  Rect? clip;
  for (ContainerLayer? above = pass; above != null; above = above.parent) {
    final bounds = _clipBoundsOf(above);
    if (bounds == null) continue;
    final onScreen = MatrixUtils.transformRect(
      layerToScreenNow(above, devicePixelRatio),
      bounds,
    );
    clip = clip?.intersect(onScreen) ?? onScreen;
  }
  if (clip == null) return Offset.zero;
  final corner = ViewPixels(devicePixelRatio).cornerOf(clip.topLeft);
  return Offset(math.max(corner.dx, 0), math.max(corner.dy, 0));
}

Rect? _clipBoundsOf(ContainerLayer layer) {
  if (layer is LiquidGlassBackdropFilterLayer) {
    return layer.drawsInOwnPass ? layer.clip : null;
  }
  final (shape, behavior) = clipOfLayer(layer);
  return behavior == Clip.none ? null : shapeOfLayerClip(shape)?.bounds;
}
