import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Keeps [motion] told where [source] is, in the resolve phase of each frame
/// in which it moved while it is shown; a frame in which it stays runs no
/// resolve round for it.
@internal
class const SourceFollower({
  /// The source followed.
  required final MotionSource source,

  /// The motion told.
  required final Sourced motion,
  super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Tells [motion] where [source] is.
  this;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSourceFollower(source, motion);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final follower = renderObject as _RenderSourceFollower;
    follower.source = source;
    follower.motion = motion;
  }
}

class _RenderSourceFollower(var MotionSource source, var Sourced motion)
    extends RenderProxyBox
    with MotionResolveHost {
  SourceGeometry? _told;
  bool _first = true;

  @override
  bool get resolvesEveryFrame => _first || source.geometry != _told;

  @override
  void resolve() {
    final geometry = source.geometry;
    if (!_first && geometry == _told) return;
    _first = false;
    _told = geometry;
    motion.sourceMoved(motion.clock.now, geometry);
  }
}
