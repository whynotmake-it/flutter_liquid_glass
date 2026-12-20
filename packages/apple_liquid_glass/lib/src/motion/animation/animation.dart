import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';
import 'package:meta/meta.dart';

part 'package:apple_liquid_glass/src/motion/animation/simulation.dart';
part 'package:apple_liquid_glass/src/motion/animation/spring.dart';
part 'package:apple_liquid_glass/src/motion/animation/timing.dart';

/// How a value travels from its current state to a new target: a physically
/// damped [Spring], a duration-based [TimingCurve], or an app's own
/// [MotionSimulation].
///
/// An app's kind extends [MotionSimulation]. Later versions may add kinds,
/// so a switch over an animation keeps an arm for the others.
///
/// UIKit: `UITimingCurveProvider` (`UISpringTimingParameters` and
/// `UICubicTimingParameters`). SwiftUI: `Animation`, with
/// `CustomAnimation` for an app's own.
///
/// See also:
///
///  * [Spring], the physical kind.
///  * [TimingCurve], the timed kind.
///  * [MotionSimulation], an app's kind.
///  * `withAnimation`, which animates changes with one.
@immutable
abstract base class const MotionAnimation._() {
  /// Whether the animation finishes immediately without traveling over time.
  bool get isImmediate;

  /// The alternative animation to use under Reduce Motion, or null to keep
  /// this animation.
  MotionAnimation? get reduced;

  /// This animation, or its [reduced] alternative when [reduceMotion] holds.
  MotionAnimation resolve({required bool reduceMotion}) =>
      reduceMotion ? (reduced ?? this) : this;
}
