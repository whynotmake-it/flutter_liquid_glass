import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:meta/meta.dart';

/// The four channels a flex deforms a surface by: the scale of its width
/// and height and the drift of its center.
@immutable
final class const FlexValues({
  /// The scale of the surface's width.
  required final double scaleX,

  /// The scale of the surface's height.
  required final double scaleY,

  /// The drift of the surface's center along x.
  required final double driftX,

  /// The drift of the surface's center along y.
  required final double driftY,
}) {
  /// Creates the channels' values.
  this;

  /// How far the surface's center shows shifted: the drift times the
  /// scale, as UIKit scales the drifted surface.
  Offset get lean => Offset(driftX * scaleX, driftY * scaleY);

  @override
  bool operator ==(Object other) =>
      other is FlexValues &&
      other.scaleX == scaleX &&
      other.scaleY == scaleY &&
      other.driftX == driftX &&
      other.driftY == driftY;

  @override
  int get hashCode => Object.hash(scaleX, scaleY, driftX, driftY);

  @override
  String toString() => 'FlexValues($scaleX, $scaleY, $driftX, $driftY)';
}

/// The targets of the glass press iOS gives, the one machine that lifts,
/// stretches and shifts every flexible glass surface under a finger
/// (`GlassPressMotion` runs it), and the menu's variant with its pulse channel
/// ([menuTargets]).
///
/// Each of the four channels moves on the spec's [FlexSpec.channelSpring]
/// ([chaseFlexChannel]).
@internal
abstract final class FlexInteraction() {
  /// The share of the stretch threshold a finger travelling inside the surface
  /// counts: inside, the stretch grows by a quarter of what the same travel
  /// beyond the edge adds.
  ///
  /// Measured (lens-and-flex passport, "Spec").
  static const double inBoundsWeight = 0.25;

  /// The slope at which a movement scale enters its soft limit ([softClamp]).
  ///
  /// Measured (lens-and-flex passport, "Spec").
  static const double softness = RubberBand.defaultCoefficient;

  /// A flex at rest.
  static const FlexValues rest = FlexValues(
    scaleX: 1,
    scaleY: 1,
    driftX: 0,
    driftY: 0,
  );

  /// The targets of UIKit's dynamic flex for a finger on a surface of
  /// [size] with tuning [spec].
  ///
  /// [translation] is the finger's travel since the touch-down,
  /// [inBounds] the same travel with the finger clamped into the surface.
  /// With [lift] both scales start from the lift over the long side L,
  /// `s = (L + liftScalePoints) / L`; with [stretch], along x (y likewise
  /// with H, the scales swapped):
  ///
  /// ```text
  /// kx = |it.x| / (4 T) + (|t.x| - |it.x|) / T   (0 when t.x is 0)
  /// sx = s + kx, sy = s - kx, dx = sign(t.x) kx W
  /// ```
  ///
  /// T the spec's stretch threshold.
  static FlexValues dynamicTargets({
    required FlexSpec spec,
    required Size size,
    required Offset translation,
    required Offset inBounds,
    bool lift = true,
    bool stretch = true,
  }) {
    if (size.width <= 0 || size.height <= 0) return rest;
    final s = lift ? spec.liftScaleFor(size) : 1.0;
    var sx = s;
    var sy = s;
    var dx = 0.0;
    var dy = 0.0;
    final threshold = spec.scaleDistanceThreshold;
    if (stretch && threshold > 0) {
      final kx = stretchOf(translation.dx, inBounds.dx, threshold);
      final ky = stretchOf(translation.dy, inBounds.dy, threshold);
      sx += kx - ky;
      sy += ky - kx;
      dx = _sign(translation.dx) * kx * size.width;
      dy = _sign(translation.dy) * ky * size.height;
    }
    return FlexValues(scaleX: sx, scaleY: sy, driftX: dx, driftY: dy);
  }

  /// The stretch along one axis of a finger that travelled [travel] since
  /// the touch-down, [inBounds] of it inside the surface:
  /// `(w |it| + |t| - |it|) / T` with [weight] w ([inBoundsWeight] unless
  /// given), zero without travel.
  static double stretchOf(
    double travel,
    double inBounds,
    double threshold, {
    double weight = inBoundsWeight,
  }) {
    if (travel == 0) return 0;
    final inside = inBounds.abs();
    return (weight * inside + travel.abs() - inside) / threshold;
  }

  /// The scales movement may take a surface [extent] long to along that axis:
  /// the spec's movement points either way, within its movement scale bounds.
  static ({double low, double high}) movementBounds(
    FlexSpec spec,
    double extent,
  ) {
    final points = spec.movementScalePoints;
    return (
      low: math.max(spec.movementMinScale, (extent - points) / extent),
      high: math.min(spec.movementMaxScale, (extent + points) / extent),
    );
  }

  /// [value] eased into the range from [low] to [high]: unchanged inside, and
  /// beyond an end it approaches a third of the range further out, entering at
  /// the slope [softness].
  ///
  /// The easing curve is a hyperbolic tangent.
  static double softClamp(double value, double low, double high) {
    final margin = (high - low) / 3;
    if (margin <= 0) return value.clamp(low, high);
    if (value > high) {
      return high + margin * _tanh(softness * (value - high) / margin);
    }
    if (value < low) {
      return low + margin * _tanh(softness * (value - low) / margin);
    }
    return value;
  }

  /// [base] with the movement of a surface of [size] added: [acceleration]
  /// is the filtered rate of change of its speed along each axis and
  /// [velocity] its filtered velocity, as the flex integrator reports
  /// them.
  ///
  /// Along x (y likewise, the axes swapped), with m = a.x / N (N the
  /// spec's movement normalization) and the bounds of [movementBounds]:
  ///
  /// ```text
  /// Lx = soft(1 + m (hiX - 1)), sx += Lx - 1, sy += soft(1 + m (loY - 1)) - 1
  /// dx += (1 - Lx) W / 2 sign(v.x)
  /// ```
  ///
  /// so a surface speeding up grows along its motion, narrows across it and its
  /// trailing edge lags. The lens deformation measured on UISegmentedControl
  /// and UITabBar follows the same law with [FlexSpec.loupeForSize].
  static FlexValues withMovement(
    FlexValues base, {
    required FlexSpec spec,
    required Size size,
    required Offset acceleration,
    required Offset velocity,
  }) {
    final n = spec.movementNormalizationFactor;
    final x = movementBounds(spec, size.width);
    final y = movementBounds(spec, size.height);
    var FlexValues(:scaleX, :scaleY, :driftX, :driftY) = base;
    final mx = acceleration.dx / n;
    if (mx != 0 && !mx.isNaN) {
      final along = softClamp(1 + mx * (x.high - 1), x.low, x.high);
      scaleX += along - 1;
      driftX += (1 - along) * 0.5 * size.width * _sign(velocity.dx);
      scaleY += softClamp(1 + mx * (y.low - 1), y.low, y.high) - 1;
    }
    final my = acceleration.dy / n;
    if (my != 0 && !my.isNaN) {
      final along = softClamp(1 + my * (y.high - 1), y.low, y.high);
      scaleY += along - 1;
      driftY += (1 - along) * 0.5 * size.height * _sign(velocity.dy);
      scaleX += softClamp(1 + my * (x.low - 1), x.low, x.high) - 1;
    }
    return FlexValues(
      scaleX: scaleX,
      scaleY: scaleY,
      driftX: driftX,
      driftY: driftY,
    );
  }

  /// The targets of UIKit's menu flex: the stretch an open menu of [size]
  /// takes under a finger and its pulse.
  ///
  /// [translation] is the finger's travel from its touch-down, [inBounds]
  /// its travel clamped into the menu, [velocity] the pulse channel's
  /// velocity (its stepped pulse channel) and [side] +1 for a menu below its
  /// button, -1 above it. Along x (y likewise with H):
  ///
  /// ```text
  /// kx = stretchOf(t.x, it.x, T, weight: P / W)
  /// sx = 1 + kx - ky, sy = 1 - kx + ky
  /// dx = sign(t.x) kx W, dy = sign(t.y) ky H
  /// p = velocity side / pulse normalization
  /// sx *= 1 - pulseX p / W, sy *= 1 + pulseY p / H,
  /// dy += side driftRatio pulseY p
  /// sx, sy clamped to the spec's movement min and max scales
  /// ```
  ///
  /// T the spec's stretch threshold and P [inBoundsPoints].
  static FlexValues menuTargets({
    required FlexSpec spec,
    required double inBoundsPoints,
    required Offset translation,
    required Offset inBounds,
    required Size size,
    required double velocity,
    required double side,
  }) {
    final w = size.width;
    final h = size.height;
    final threshold = spec.scaleDistanceThreshold;
    final kx = stretchOf(
      translation.dx,
      inBounds.dx,
      threshold,
      weight: inBoundsPoints / w,
    );
    final ky = stretchOf(
      translation.dy,
      inBounds.dy,
      threshold,
      weight: inBoundsPoints / h,
    );
    final p = velocity * side / spec.interactionPulseNormalizationFactor;
    final sx = (1 + kx - ky) * (1 - p * spec.interactionPulseScaleX / w);
    final sy = (1 - kx + ky) * (1 + p * spec.interactionPulseScaleY / h);
    return FlexValues(
      scaleX: sx.clamp(spec.movementMinScale, spec.movementMaxScale),
      scaleY: sy.clamp(spec.movementMinScale, spec.movementMaxScale),
      driftX: _sign(translation.dx) * kx * w,
      driftY:
          _sign(translation.dy) * ky * h +
          side *
              spec.interactionPulseDriftRatio *
              spec.interactionPulseScaleY *
              p,
    );
  }

  /// The farthest a unit of pulse velocity moves an edge of a menu under
  /// [spec] by [menuTargets]: half its width's pulse, or its height's with
  /// the drift that follows it, over the pulse normalization.
  static double pulseReach(FlexSpec spec) =>
      math.max(
        spec.interactionPulseScaleX / 2,
        spec.interactionPulseScaleY * (1 + spec.interactionPulseDriftRatio),
      ) /
      spec.interactionPulseNormalizationFactor;

  static double _sign(double x) => x.isNegative ? -1 : 1;

  static double _tanh(double x) {
    final e = math.exp(-2 * x.abs());
    final y = (1 - e) / (1 + e);
    return x.isNegative ? -y : y;
  }
}

/// Sends a flex [channel] toward [target] at time [t] on [spring], on its
/// tracking spring when [tracking].
///
/// A target equal to the channel's current one changes nothing, not even the
/// spring, so a finger that holds still never re-anchors the spring or pushes
/// it with [Spring.impulse].
///
/// Measured on the open menu of an iPhone 16 Pro (lens-and-flex passport,
/// "Spec").
@internal
void chaseFlexChannel(
  MotionValue<double> channel,
  double t,
  double target,
  Spring spring, {
  bool tracking = false,
}) {
  if (target == channel.target) return;
  channel.retarget(t, target, spring: spring, tracking: tracking);
}

/// The four channels of a flex ([FlexValues]) that a motion owns, each
/// chasing its target ([chaseFlexChannel]).
///
/// While it [holdsStill] every chase heads to rest, so a finger neither
/// lifts, stretches nor shifts the surface: its owner holds it still under
/// Reduce Motion, read as a touch begins.
@internal
final class FlexChannels(
  P Function<P extends MotionPart>(P part) own, {
  required double Function() rest,
  required double Function() extent,
}) {
  /// Channels at rest, registered with [own], the owning motion's own.
  ///
  /// A drift rests within [rest] points, a scale within [rest] points of a
  /// surface whose larger side is [extent].
  this {
    double scaleRest() => rest() / math.max(extent(), 1);
    _scaleX = own(MotionValue<double>(1, restDistance: scaleRest));
    _scaleY = own(MotionValue<double>(1, restDistance: scaleRest));
    _driftX = own(MotionValue<double>(0, restDistance: rest));
    _driftY = own(MotionValue<double>(0, restDistance: rest));
  }

  late final MotionValue<double> _scaleX;
  late final MotionValue<double> _scaleY;
  late final MotionValue<double> _driftX;
  late final MotionValue<double> _driftY;

  /// Whether the flex holds still, every chase heading to rest.
  bool holdsStill = false;

  /// The scale along x at time [t].
  double scaleXAt(double t) => _scaleX.valueAt(t);

  /// The scale along y at time [t].
  double scaleYAt(double t) => _scaleY.valueAt(t);

  /// The channels at time [t].
  FlexValues valuesAt(double t) => FlexValues(
    scaleX: _scaleX.valueAt(t),
    scaleY: _scaleY.valueAt(t),
    driftX: _driftX.valueAt(t),
    driftY: _driftY.valueAt(t),
  );

  /// Puts every channel where [other] has it at time [t], at its speed.
  void startFrom(double t, FlexChannels other) {
    for (final (own, from) in [
      (_scaleX, other._scaleX),
      (_scaleY, other._scaleY),
      (_driftX, other._driftX),
      (_driftY, other._driftY),
    ]) {
      own.setPresentation(t, from.valueAt(t), velocity: from.velocityAt(t));
    }
  }

  /// Sends every channel toward [to] at time [t] on [spring], on its
  /// tracking spring when [tracking]; toward rest while the flex
  /// [holdsStill].
  void chase(
    double t,
    FlexValues to,
    Spring spring, {
    bool tracking = false,
  }) {
    final target = holdsStill ? FlexInteraction.rest : to;
    chaseFlexChannel(_scaleX, t, target.scaleX, spring, tracking: tracking);
    chaseFlexChannel(_scaleY, t, target.scaleY, spring, tracking: tracking);
    chaseFlexChannel(_driftX, t, target.driftX, spring, tracking: tracking);
    chaseFlexChannel(_driftY, t, target.driftY, spring, tracking: tracking);
  }
}
