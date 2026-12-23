import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Clips its child to a glass body, so content laid over the glass ends
/// where the renderer draws the glass's edge.
///
/// See also:
///
///  * [GlassBody.of], the body each frame draws.
///  * `GlassSurface`, which clips its content so by itself.
///  * [ClipPath], Flutter's clip to a path.
class GlassClip extends StatelessWidget {
  /// Clips [child] to a body of [shape] that fills the child's box.
  const GlassClip({required LiquidShape this.shape, super.key, this.child})
    : frame = null;

  /// Clips [child] to the body each of [frame]'s frames draws in the child's
  /// box: its outline, or its shape where it is drawn.
  ///
  /// The clip follows the frames without a rebuild. They come from any
  /// source: a [MotionSelection] of the motion that moves the body, or the
  /// frames an owner writes, such as those of a `GlassSurface.written` body
  /// or a bar's capsule.
  const GlassClip.live({
    required ValueListenable<GlassFrame> this.frame,
    super.key,
    this.child,
  }) : shape = null;

  /// The body of a clip that fills the box, or null for [frame]'s.
  final LiquidShape? shape;

  /// The frames whose bodies clip, or null for [shape]'s.
  final ValueListenable<GlassFrame>? frame;

  /// The clipped widget.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return switch (shape) {
      LiquidRoundedSuperellipse(:final borderRadius) => ClipRSuperellipse(
        borderRadius: borderRadius,
        child: child,
      ),
      LiquidRoundedRectangle(:final borderRadius) => ClipRRect(
        borderRadius: borderRadius,
        child: child,
      ),
      LiquidOval() => ClipOval(child: child),
      null => ClipPath(clipper: GlassFrameClipper(frame!), child: child),
    };
  }
}

/// Clips to the body [frame] draws in the clipped box, and clips again
/// whenever [frame] changes.
///
/// See also:
///
///  * [GlassClip.live], the widget that clips with it.
///  * [GlassBody.of], the body it clips to.
@internal
class GlassFrameClipper(final ValueListenable<GlassFrame> frame)
    extends CustomClipper<Path> {
  /// Clips to the body of [frame], following it.
  this : super(reclip: frame);

  @override
  Path getClip(Size size) => GlassBody.of(frame.value, size).edgeInBox;

  @override
  bool shouldReclip(GlassFrameClipper oldClipper) => oldClipper.frame != frame;
}
