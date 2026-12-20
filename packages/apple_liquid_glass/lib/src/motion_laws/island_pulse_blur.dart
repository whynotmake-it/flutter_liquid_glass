import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:meta/meta.dart';

/// The blur over an island's content while it pulses for an island that
/// grows out of it or shrinks into it: 10 [S(t) - S(t - 0.16)] points, S a
/// step on a spring of duration 0.5 and bounce 0.3, which peaks at about
/// 7.5 at 0.21 s and is gone by about 0.47 s (islands passport, partner
/// pulse and kick, blur channel, iOS 27.2 simulator; fit rms 0.18).
///
/// It blurs the content alone: SwiftUI blurs the partner's host layer,
/// while the container's group draws its glass.
@internal
final class GlassIslandPulseBlur({super.clock}) extends Motion {
  /// Creates the blur, at none.
  this;

  /// The blur a step comes to, in points.
  static const double amount = 10;

  /// How long the trailing step waits behind the leading one, in seconds.
  static const double lag = 0.16;

  /// The spring of each step: duration 0.5, bounce 0.3, SwiftUI's bouncy.
  static const spring = Spring.bouncy;

  late final MotionValue<double> _lead = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );
  late final MotionValue<double> _trail = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );

  int _pulses = 0;
  double _pulsedAt = double.nan;

  /// The blur now, in points: never below none, where the leading step's
  /// spring swings back under the trailing one.
  double get blur {
    final t = now;
    return math.max(0, amount * (_lead.valueAt(t) - _trail.valueAt(t)));
  }

  /// Pulses at [t], [delay] seconds later. The partner of several islands
  /// in one change pulses once; a pulse in a later frame adds to one still
  /// running.
  void pulse(double t, {double delay = 0}) {
    if (t == _pulsedAt) return;
    _pulsedAt = t;
    _pulses++;
    final target = _pulses.toDouble();
    _lead.retarget(t, target, spring: spring, delay: delay);
    _trail.retarget(t, target, spring: spring, delay: lag + delay);
  }
}
