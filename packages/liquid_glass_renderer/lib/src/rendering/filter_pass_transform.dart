import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/rendering/ancestor_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:meta/meta.dart';

/// Transform from [owner]'s local coordinates to the logical coordinates of
/// the render pass its image filters run in, plus [translation], retained
/// compositor motion applied below [owner].
///
/// Filter fragment coordinates are local to the innermost enclosing pass: the
/// screen at the root, else a seeded fractional-opacity pass
/// ([insideOpacityPass]) bounded by the enclosing clips.
@internal
Matrix4 filterPassTransform(
  TransformTrackingRenderObjectMixin owner, {
  required bool insideOpacityPass,
  required double devicePixelRatio,
  required Offset translation,
}) {
  final Matrix4 transform;
  if (insideOpacityPass) {
    final origin = _opacityPassOrigin(owner, devicePixelRatio);
    transform = owner.transformToScreen()
      ..leftTranslateByDouble(-origin.dx, -origin.dy, 0, 1);
  } else {
    transform = owner.transformToScreen();
  }
  if (translation != Offset.zero) {
    transform.multiply(
      Matrix4.translationValues(translation.dx, translation.dy, 0),
    );
  }
  return transform;
}

// The screen-space origin of the opacity pass [owner] paints into while
// inside one: Impeller bounds that pass by the enclosing clips, rounded out
// to device pixels. Zero when nothing clips.
Offset _opacityPassOrigin(RenderObject owner, double devicePixelRatio) {
  final clip = screenClipAbove(owner);
  if (clip == null) return Offset.zero;
  return ViewPixels(devicePixelRatio).cornerOf(clip.topLeft);
}
