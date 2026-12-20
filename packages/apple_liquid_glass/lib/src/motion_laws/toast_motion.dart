import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/painting.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show RubberBand;

/// How a toast moves.
///
/// UIKit has no toast: every number here is this package's own, chosen to
/// read like the system's notices at the top of the screen, and none is
/// measured.
///
/// See also:
///
///  * `GlassToaster`, the widget that runs it.
abstract final class ToastMotion() {
  /// How the toasts of a toaster come, go and make room: a toast drops in
  /// from half its height above at nine tenths of its size, and leaves the
  /// same way.
  static const LayoutPlanner planner = LayoutPlanner.flip(
    animation: Spring.response(0.4, dampingRatio: 0.85),
    insert: MotionPose(offsetFraction: Offset(0, -0.5), scale: 0.9, opacity: 0),
    remove: MotionPose(offsetFraction: Offset(0, -0.5), scale: 0.9, opacity: 0),
  );

  /// Returns [drag], a toast's offset from its place, to 0: the toast was
  /// let go of short of a dismissal.
  static void settle(MotionValue<double> drag) =>
      withSpring(_settle, () => drag.target = 0);

  /// How a toast follows a finger: freely up, resisting down.
  static const RubberBand drag = RubberBand(
    double.negativeInfinity,
    0,
    dimension: 24,
  );

  /// How far up a toast travels before a release dismisses it.
  static const double dismissTravel = 16;

  /// How fast up a release dismisses a toast however far it traveled, in
  /// points a second.
  static const double dismissVelocity = 300;

  /// Whether a release [travel] points from its place, moving at [velocity]
  /// points a second (both negative up), dismisses the toast: it travelled past
  /// [dismissTravel] or flicks up faster than [dismissVelocity].
  ///
  /// Its momentum carries it nowhere.
  static bool dismisses(double travel, double velocity) =>
      _dismissal.passes(travel, velocity);

  static const ProjectionExit _dismissal = ProjectionExit(
    threshold: -dismissTravel,
    direction: ProjectionDirection.backward,
    flickVelocity: dismissVelocity,
  );
}

const Spring _settle = Spring.smooth;
