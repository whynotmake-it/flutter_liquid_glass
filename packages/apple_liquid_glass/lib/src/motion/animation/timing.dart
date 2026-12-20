part of 'package:apple_liquid_glass/src/motion/animation/animation.dart';

/// A duration-and-curve animation, matching UIKit's `UICubicTimingParameters`
/// / `CABasicAnimation` and SwiftUI's timed `Animation` presets.
///
/// By default a new [TimingCurve] retargets a `MotionValue` from where its
/// course stands when the curve starts. With [additive] true, the model jumps
/// to the new target and adds an offset curve from the previous target to 0,
/// so it sums with the curves, spring or simulation already running, without
/// a jump in place or velocity (Core Animation's `isAdditive = YES`).
///
/// UIKit picks by property: a layer's geometry stacks additively, its opacity
/// and colors replace. A value does not know which it animates, so a curve is
/// plain unless it says otherwise; `MotionRect` stacks its curves as geometry.
///
/// See also:
///
///  * [Spring], for motion that keeps its velocity when it turns.
///  * `withAnimation`, which animates changes on a curve.
///  * [Curve], the Flutter function of progress it wraps.
@immutable
final class const TimingCurve({
  /// The duration of the curve, in seconds.
  final double duration = defaultDuration,

  /// The unit-interval timing function mapping `[0, 1]` to progress.
  final Curve curve = Curves.easeInOut,

  /// Whether the curve sums with what the value runs (curves and a spring's
  /// or a simulation's course) instead of replacing it from where the value
  /// is.
  final bool additive = false,
  @override final MotionAnimation? reduced,
}) extends MotionAnimation {
  /// Creates a timed curve of [duration] seconds using [curve].
  this : assert(duration >= 0, 'duration must be non-negative'), super._();

  /// UIKit's default ease-in-out curve (`UIView.AnimationCurve.easeInOut`),
  /// the SDK's [Curves.easeInOut].
  const TimingCurve.easeInOut({
    double duration = defaultDuration,
    bool additive = false,
    MotionAnimation? reduced,
  }) : this(
         duration: duration,
         curve: Curves.easeInOut,
         additive: additive,
         reduced: reduced,
       );

  /// UIKit's ease-in curve (`UIView.AnimationCurve.easeIn`), the SDK's
  /// [Curves.easeIn].
  const TimingCurve.easeIn({
    double duration = defaultDuration,
    bool additive = false,
    MotionAnimation? reduced,
  }) : this(
         duration: duration,
         curve: Curves.easeIn,
         additive: additive,
         reduced: reduced,
       );

  /// UIKit's ease-out curve (`UIView.AnimationCurve.easeOut`), the SDK's
  /// [Curves.easeOut].
  const TimingCurve.easeOut({
    double duration = defaultDuration,
    bool additive = false,
    MotionAnimation? reduced,
  }) : this(
         duration: duration,
         curve: Curves.easeOut,
         additive: additive,
         reduced: reduced,
       );

  /// A constant-speed linear curve (UIKit curve 3).
  const TimingCurve.linear({
    double duration = defaultDuration,
    bool additive = false,
    MotionAnimation? reduced,
  }) : this(
         duration: duration,
         curve: Curves.linear,
         additive: additive,
         reduced: reduced,
       );

  /// UIKit's CSS ease curve, the default of `UICubicTimingParameters()`:
  /// the SDK's [Curves.ease].
  const TimingCurve.ease({
    double duration = defaultDuration,
    bool additive = false,
    MotionAnimation? reduced,
  }) : this(
         duration: duration,
         curve: Curves.ease,
         additive: additive,
         reduced: reduced,
       );

  /// A half-cosine ease-in-out `(1 - cos(pi * t)) / 2`, matching
  /// `UIScrollView.setContentOffset(_:animated:)` (0.3 s default) and
  /// `UIDatePicker` month paging.
  ///
  /// Fitted to the iOS 27.2 simulator's frames (scroll API passport,
  /// "Animated scrolls").
  const TimingCurve.sineInOut({
    double duration = 0.3,
    bool additive = false,
    MotionAnimation? reduced,
  }) : this(
         duration: duration,
         curve: uikitSineInOut,
         additive: additive,
         reduced: reduced,
       );

  /// SwiftUI's duration of a timed animation, in seconds, which the named
  /// curves default to.
  ///
  /// Fitted to the iOS 27.2 simulator's frames (animation API passport,
  /// "SwiftUI `Animation` through `UIView.animate`").
  static const double defaultDuration = 0.35;

  /// UIKit animation curve 4 (`(0.66, 0) -> (0.33, 1)`).
  ///
  /// Measured on the iOS 27.2 simulator (animation API passport, "Curves").
  static const Curve uikitSharpEaseInOut = Cubic(0.66, 0, 0.33, 1);

  /// Half-cosine ease-in-out: `(1 - cos(pi * t)) / 2`.
  ///
  /// Fitted to the iOS 27.2 simulator's frames (scroll API passport,
  /// "Animated scrolls").
  static const Curve uikitSineInOut = _SineInOutCurve();

  @override
  bool get isImmediate => duration <= 0;

  /// Evaluates the curve's normalized progress at [elapsed] seconds.
  double progressAt(double elapsed) {
    if (elapsed <= 0) return 0;
    if (duration <= 0 || elapsed >= duration) return 1;
    return curve.transform(elapsed / duration);
  }

  /// Evaluates the time derivative of progress at [elapsed] seconds
  /// (per second): exactly for a [Cubic], whose `transform` is only good to
  /// a thousandth, and by centered finite differences for any other curve.
  double progressVelocityAt(double elapsed) {
    if (duration <= 0 || elapsed <= 0 || elapsed >= duration) return 0;
    final u = elapsed / duration;
    if (curve case final Cubic cubic) return _slope(cubic, u) / duration;
    const eps = 1e-5;
    final lo = math.max<double>(0, u - eps);
    final hi = math.min<double>(1, u + eps);
    return (curve.transform(hi) - curve.transform(lo)) / ((hi - lo) * duration);
  }

  // dy/dx of [cubic] where x is [u]: the curve's parameter found by halving
  // (x grows with it), then the ratio of the two derivatives there.
  static double _slope(Cubic cubic, double u) {
    double along(double p1, double p2, double s) =>
        3 * p1 * (1 - s) * (1 - s) * s + 3 * p2 * (1 - s) * s * s + s * s * s;
    double rate(double p1, double p2, double s) =>
        3 * p1 * (1 - s) * (1 - 3 * s) + 3 * p2 * s * (2 - 3 * s) + 3 * s * s;
    var lo = 0.0;
    var hi = 1.0;
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) / 2;
      if (along(cubic.a, cubic.c, mid) < u) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final s = (lo + hi) / 2;
    final dx = rate(cubic.a, cubic.c, s);
    return dx.abs() < 1e-12 ? 0 : rate(cubic.b, cubic.d, s) / dx;
  }

  /// Returns a copy of this timing curve with the given fields replaced.
  TimingCurve copyWith({
    double? duration,
    Curve? curve,
    bool? additive,
    MotionAnimation? reduced,
  }) => TimingCurve(
    duration: duration ?? this.duration,
    curve: curve ?? this.curve,
    additive: additive ?? this.additive,
    reduced: reduced ?? this.reduced,
  );

  @override
  bool operator ==(Object other) =>
      other is TimingCurve &&
      other.duration == duration &&
      other.curve == curve &&
      other.additive == additive &&
      other.reduced == reduced;

  @override
  int get hashCode => Object.hash(duration, curve, additive, reduced);

  @override
  String toString() =>
      'TimingCurve(duration: $duration, curve: $curve'
      '${additive ? ', additive: true' : ''})';
}

final class const _SineInOutCurve() extends Curve {
  @override
  double transformInternal(double t) => (1 - math.cos(math.pi * t)) / 2;

  @override
  String toString() => 'TimingCurve.uikitSineInOut';
}
