part of 'package:apple_liquid_glass/src/motion/animation/animation.dart';

/// An animation an app defines: each component of a value runs a Flutter
/// [Simulation] from where it stands, at the velocity it moves, to its new
/// target (SwiftUI's `CustomAnimation`).
///
/// A change takes the value over as a [Spring] does: its course starts from
/// where the value is and how fast it moves there. A [TimingCurve] with
/// `additive` sums with a course still running, and a plain one takes the
/// value over from it.
///
/// The value finds when it rests as the change starts, not frame by frame:
/// the first time [Simulation.isDone] answers true, so once done a
/// simulation stays done, and ends at the `to` it was given. One that is
/// not done within an hour runs until the next change.
///
/// ```dart
/// final class Glide extends MotionSimulation {
///   const Glide({this.duration = 0.4});
///
///   final double duration;
///
///   @override
///   Simulation simulate(double from, double to, double velocity) =>
///       GlideSimulation(from, to, velocity, duration: duration);
/// }
/// ```
///
/// See also:
///
///  * [Spring], whose course keeps its velocity the same way.
///  * [Simulation], what each component runs.
abstract base class const MotionSimulation({
  @override final MotionAnimation? reduced,
}) extends MotionAnimation {
  /// Creates an animation whose components run [simulate]'s simulations.
  this : super._();

  @override
  bool get isImmediate => false;

  /// The course of a component that stands at [from] and moves at
  /// [velocity] per second, to [to]; the same course for the same
  /// arguments, as an animator keeps the one from 0 to 1.
  ///
  /// Each component runs its own: a value of several components stands each
  /// at its target once its simulation is done.
  Simulation simulate(double from, double to, double velocity);
}

const double _longestSimulation = 3600;

/// When [simulation] is first done, in seconds from its start: a step from
/// 1/64 s doubled until it is, then the last step halved to a microsecond;
/// infinite when it is not done within an hour.
@internal
double settlingTimeOf(Simulation simulation) {
  if (simulation.isDone(0)) return 0;
  var running = 0.0;
  var done = 1 / 64;
  while (!simulation.isDone(done)) {
    if (done >= _longestSimulation) return double.infinity;
    running = done;
    done *= 2;
  }
  while (done - running > 1e-6) {
    final middle = (running + done) / 2;
    if (simulation.isDone(middle)) {
      done = middle;
    } else {
      running = middle;
    }
  }
  return done;
}
