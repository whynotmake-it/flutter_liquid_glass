import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/rect.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// A place on screen and how it moves: where a presentation grows from,
/// where a matched identity is presented.
///
/// See also:
///
///  * [Sourced], a motion that is told the geometry.
///  * `MotionSource`, which says where the source is.
///  * `MatchMembership.presented`, where a matched identity is.
@immutable
final class const SourceGeometry({
  /// The bounds, in global coordinates unless a reader says otherwise.
  required final Rect rect,

  /// The corners.
  final BorderRadius borderRadius = BorderRadius.zero,

  /// How fast [rect] moves, in its coordinates: a matched identity's
  /// flight carries its velocity here, and a place at rest none.
  final RectVelocity velocity = RectVelocity.zero,
}) {
  /// Creates the geometry of [rect] with [borderRadius], moving at
  /// [velocity].
  this;

  /// This geometry moved by [offset]: its [rect] shifted, its corners and
  /// velocity as they are.
  SourceGeometry shift(Offset offset) => offset == Offset.zero
      ? this
      : SourceGeometry(
          rect: rect.shift(offset),
          borderRadius: borderRadius,
          velocity: velocity,
        );

  @override
  bool operator ==(Object other) =>
      other is SourceGeometry &&
      other.rect == rect &&
      other.borderRadius == borderRadius &&
      other.velocity == velocity;

  @override
  int get hashCode => Object.hash(rect, borderRadius, velocity);

  @override
  String toString() => 'SourceGeometry($rect, $borderRadius, $velocity)';
}

/// A motion that grows out of a source and back into it: the shell tells
/// it where the source is when it commits and in every frame's resolve
/// phase after that, before paint.
///
/// See also:
///
///  * [SourceGeometry], what it is told.
///  * `Presented`, what a shell needs from the motion it presents.
base mixin Sourced on Motion {
  /// The source is at [geometry] at time [t]; null once nothing shows it
  /// (its widget went away), and the motion decides how to end without it.
  void sourceMoved(double t, SourceGeometry? geometry);
}
