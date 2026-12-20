import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/loupe_deformation.dart';
import 'package:meta/meta.dart';

/// The springs of the small liquid lens.
@internal
abstract final class SmallLensTuning() {
  /// The spring that lifts the lens: UIKit's small lens lift tuning, which
  /// grows it past its lifted size (peak 1.12) with
  /// [SmallLensMotion.liftVelocity].
  ///
  /// Measured (lens-and-flex passport, "Spec").
  static const liftSpring = Spring.response(0.27, dampingRatio: 0.625);

  /// The spring that fades the glass back to solid on landing.
  ///
  /// Fitted to device recordings (lens-and-flex passport, "Spec").
  static const unliftSpring = Spring.response(0.4);

  /// The spring that shrinks the lens on landing, underdamped, so the lens
  /// dips under its rest size.
  ///
  /// Fitted to device recordings (lens-and-flex passport, "Spec").
  static const sizeUnliftSpring = Spring.response(0.48, dampingRatio: 0.7);

  /// The spring the stretch follows its target on: [FlexSpec.smallLoupe]'s
  /// tracking spring.
  ///
  /// Measured (lens-and-flex passport, "Spec").
  static final stretchSpring = FlexSpec.smallLoupe.trackingSpring;
}

/// The small liquid lens of a switch's or slider's thumb.
///
/// A touch lifts it on a slightly bouncy spring (it grows and turns from its
/// solid platter into clear glass); the landing waits at least [hangTime] after
/// the lift, fades the glass back on a critically damped spring and shrinks the
/// lens on its own underdamped spring, so it dips below its rest size before it
/// settles. While it moves, the lens deforms by UIKit's flex movement law for a
/// loupe of its size ([FlexSpec.loupeForSize]): speeding up it stretches along
/// its motion, squashes across it and its trailing edge lags ([shift]), each
/// eased into the loupe's movement bounds.
///
/// The owner gives the lens position as a function of time and calls
/// [follow] whenever that course changes; the stretch filter steps once
/// per frame of the clock that steps the lens, in motion time, at the
/// position of each frame, until the lens is undeformed and the position
/// still. UIKit's filters weigh each frame the same whatever the frame
/// rate, so the stretch reacts twice as fast at 120 Hz as at 60 Hz. The
/// outputs can be read at any time.
///
/// Under Reduce Motion (the motion's [Motion.traits]) the lens never lifts, as
/// UIKit's does, and never stretches, an approximation that is not measured.
///
/// The lift and size rest within a visible step; the deformation rests
/// once its filter is still, and comes to rest undeformed with the filter
/// primed at the position.
///
/// Measured on switch and slider thumbs on a device (lens-and-flex passport,
/// "Spec").
///
/// See also:
///
///  * [SmallLensTuning], its springs.
///  * `LensMotion`, the selection lens of a segmented control or tab bar.
///  * `SwitchMotion` and `SliderMotion`, which run it.
final class SmallLensMotion({
  /// The resting size of the lens; a new one takes effect at once.
  required var Size restSize,

  /// The size of the fully lifted lens; a new one takes effect at once.
  required var Size liftedSize,
  double Function(double t)? position,
  super.clock,
}) extends Motion {
  /// Creates a lens that rests at [restSize] and lifts to [liftedSize] at
  /// [position], stepped by [clock] ([MotionClock.instance] when null) when
  /// it is a root on screen.
  this : _position = position ?? _resting {
    _loop = own(
      LensDeformationLoop(
        onStep: (t) {
          _sample(t, _position(t));
          return !_still(t);
        },
        onRest: () => resetFlex(now, _position(now)),
      ),
    );
  }

  static double _resting(double t) => 0;

  /// The lift's starting speed, in progress per second; it applies only to a
  /// lens at rest.
  ///
  /// Fitted to device recordings (lens-and-flex passport, "Spec").
  static const double liftVelocity = 18;

  /// The shortest time, in seconds, a lifted lens stays lifted.
  ///
  /// Measured (lens-and-flex passport, "Spec").
  static const double hangTime = 0.22;

  late final _progress = own(
    MotionValue<double>(
      0,
      spring: SmallLensTuning.liftSpring,
      converter: MotionConverter.opacity,
    ),
  );
  late final _size = own(
    MotionValue<double>(
      0,
      spring: SmallLensTuning.liftSpring,
      restDistance: _sizeRest,
    ),
  );
  late final _deformation = LoupeDeformation(
    scaleX: own(
      MotionValue<double>(
        1,
        spring: SmallLensTuning.stretchSpring,
        restDistance: _scaleRest,
      ),
    ),
    scaleY: own(
      MotionValue<double>(
        1,
        spring: SmallLensTuning.stretchSpring,
        restDistance: _scaleRest,
      ),
    ),
    drift: own(
      MotionValue<double>(
        0,
        spring: SmallLensTuning.stretchSpring,
        converter: MotionConverter.length,
      ),
    ),
  );
  late final LensDeformationLoop _loop;

  final double Function(double t) _position;
  double _liftStart = -double.infinity;
  double? _previous;
  static const _landing = #landing;

  double _scaleRest() => MotionRest.scale(liftedSize.width);

  /// Seconds the size trails the lift progress by: one frame.
  double get sizeLag => _loop.framePeriod;

  /// The rest of the lift's size progress: a swing that grows the lens by
  /// less than [MotionRest.length].
  double _sizeRest() => MotionRest.scale(
    math.max(
      liftedSize.width - restSize.width,
      liftedSize.height - restSize.height,
    ),
  );

  /// Whether the lens is lifted or lifting.
  bool get isLifted => _progress.target == 1;

  /// Lifts the lens at time [t], carrying its current value and velocity.
  ///
  /// The measured initial velocity applies only to a spring at rest.
  void lift(double t) {
    unschedule(_landing);
    if (isLifted || traits.reduceMotion) return;
    _liftStart = t;
    follow(t);
    final progressResting = _progress.settledAt(t);
    _progress.retarget(t, 1, spring: SmallLensTuning.liftSpring);
    if (progressResting) _progress.setVelocity(t, liftVelocity);
    final at = t + sizeLag;
    final sizeResting = _size.settledAt(at);
    _size.retarget(at, 1, spring: SmallLensTuning.liftSpring);
    if (sizeResting) _size.setVelocity(at, liftVelocity);
  }

  /// Lands the lens at time [t], or once it has hung for [hangTime].
  void unlift(double t) {
    if (!isLifted) return;
    final due = math.max(t, _liftStart + hangTime);
    if (due <= t) {
      _land(t);
    } else if (due <= now) {
      // A release stamped before the cursor lands at its own time.
      _land(due);
    } else {
      at(due, _land, slot: _landing);
    }
  }

  void _land(double t) {
    unschedule(_landing);
    follow(t);
    _progress.retarget(t, 0, spring: SmallLensTuning.unliftSpring);
    _size.retarget(t, 0, spring: SmallLensTuning.sizeUnliftSpring);
  }

  /// Tells the lens that its position's course changed at [t], so the
  /// stretch filter follows it again.
  void follow(double t) => _loop.wake(t);

  void _sample(double t, double position) {
    _deformation
      ..step(_previous ?? position, _loop.framePeriod)
      ..retarget(t, size: size(t), reduced: traits.reduceMotion);
    _previous = position + shift(t);
  }

  /// Primes the deformation loop at [position] after a discontinuous
  /// programmatic move or a relayout, restoring an undeformed lens.
  void resetFlex(double t, double position) {
    _previous = position;
    _deformation.reset(t, position);
  }

  /// The lift progress at time [t]: 0 solid and resting, 1 clear and
  /// lifted; it may overshoot slightly.
  double progress(double t) => _progress.valueAt(t);

  /// The lens size at time [t], stretch excluded.
  Size size(double t) {
    final q = _size.valueAt(t);
    return Size(
      restSize.width + (liftedSize.width - restSize.width) * q,
      restSize.height + (liftedSize.height - restSize.height) * q,
    );
  }

  /// The stretch along the track at time [t].
  double scaleX(double t) => _deformation.scaleX.valueAt(t);

  /// The squash across the track at time [t].
  double scaleY(double t) => math.max(1e-6, _deformation.scaleY.valueAt(t));

  /// How far the lens shows shifted along the track at time [t]: its trailing
  /// edge lags while it speeds up.
  ///
  /// The drift times the scale, as UIKit scales the drifted lens.
  double shift(double t) => _deformation.shiftAt(t);

  // Whether the deformation is still at [t], with nothing left to follow:
  // undeformed, its targets at rest, and the position no further than a
  // visible step from where the next frame samples it.
  bool _still(double t) =>
      _deformation.restsUndeformedAt(t) &&
      (_position(t + _loop.framePeriod) - _position(t)).abs() <
          MotionRest.length;
}
