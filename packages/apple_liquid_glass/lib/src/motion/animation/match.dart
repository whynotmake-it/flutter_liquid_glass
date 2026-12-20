import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:apple_liquid_glass/src/motion/animation/converter.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/rect.dart';
import 'package:apple_liquid_glass/src/motion/animation/source_geometry.dart';
import 'package:apple_liquid_glass/src/motion/animation/value.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// How a matched identity's geometry moves when its owner changes: the
/// animations its rect and corners fly on.
///
/// SwiftUI: the animation of the transaction a `matchedGeometryEffect`
/// changes in. Flutter: a `Hero`'s `createRectTween`.
///
/// A change made inside `withAnimation` or `withSpring` flies on that
/// animation instead, and one made inside `withoutAnimation` cuts.
///
/// Under Reduce Motion a flight takes each animation's reduced form
/// ([MotionAnimation.reduced]), as a `MotionValue` does, and flies on the
/// animation itself where it has none; a center animation whose reduced
/// form is immediate cuts:
///
/// ```dart
/// const MatchPolicy(
///   animation: .all(Spring(reduced: Spring.immediate)),
/// )
/// ```
///
/// See also:
///
///  * `Matched`, the widget whose flights it shapes.
///  * [RectAnimation], the animations of the rect.
@immutable
final class const MatchPolicy({
  /// The animations of the flight's center, width and height.
  final RectAnimation animation = const RectAnimation.all(Spring.smooth),
}) {
  /// Flies on [animation], [Spring.smooth] on every axis by default; the
  /// corners move on the center's.
  this;

  @override
  bool operator ==(Object other) =>
      other is MatchPolicy && other.animation == animation;

  @override
  int get hashCode => animation.hashCode;

  @override
  String toString() => 'MatchPolicy(animation: $animation)';
}

/// The flight of one matched identity from the geometry it was presented
/// at to its new owner's, in the space its entry flies it in: a rect on
/// an animation per axis and its four corners on the center's.
@internal
final class MatchFlight(final SourceGeometry _from, {super.clock})
    extends Motion {
  /// Starts a flight at `from`, moving at its velocity.
  this;

  late final MotionRect _rect = own(_launched());

  MotionRect _launched() {
    final rect = MotionRect(_from.rect);
    if (_from.velocity != RectVelocity.zero) {
      rect.setVelocity(clock.now, _from.velocity);
    }
    return rect;
  }

  late final MotionValue<BorderRadius> _corners = own(
    MotionValue<BorderRadius>(_from.borderRadius),
  );

  /// Flies from where the flight is at [t], keeping its velocity, to [to]
  /// on [animation], keeping its course for [delay] seconds first.
  void fly(
    double t,
    SourceGeometry to,
    RectAnimation animation, {
    double delay = 0,
  }) {
    _rect.retarget(t, to.rect, animation: animation, delay: delay);
    _corners.animate(
      t,
      to.borderRadius,
      animation: animation.center,
      delay: delay,
    );
  }

  /// Where the flight's rect is headed.
  Rect get target => _rect.target;

  /// Where the flight is at [t], and how fast it moves there.
  SourceGeometry geometryAt(double t) => SourceGeometry(
    rect: _rect.valueAt(t),
    borderRadius: _corners.valueAt(t),
    velocity: _rect.velocityAt(t),
  );
}

/// The cross-fade of one matched identity from its previous owner to its
/// new one under Prefer Cross-Fade Transitions: a progress from 0 to 1.
@internal
final class MatchFade({super.clock}) extends Motion {
  /// Starts a fade at 0.
  this;

  late final MotionValue<double> _progress = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );

  /// Fades in from [t] on [animation].
  void start(double t, MotionAnimation animation) =>
      _progress.animate(t, 1, animation: animation);

  /// How far the new owner has faded in at [t], 0 to 1.
  double progressAt(double t) => _progress.valueAt(t).clamp(0.0, 1.0);
}
