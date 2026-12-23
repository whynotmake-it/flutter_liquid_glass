import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';

/// UIKit's progress view as its progress changes: an animated change moves at
/// one bar a second, [fraction] travelling linearly for as many seconds as the
/// progress changes, and at least [fadeDuration] when the fill appears or
/// leaves, its [opacity] ramping on the same clock.
///
/// Each change is additive, as Core Animation's are: the new value at once with
/// an offset from the old one running to 0, so changes that overlap sum.
///
/// Measured on the iOS 27 simulator and an iPhone 16 Pro, frame for frame
/// (progress-view passport, "Spec" and "Device"). NEAR: a fill that takes
/// minutes ([run]) grows a third of a point at a time, one pixel of an
/// iPhone's screen, where iOS draws every frame.
///
/// See also:
///
///  * `GlassProgressView`, the widget that runs it.
final class ProgressMotion({
  required final double _progress,
  super.clock,
}) extends Motion {
  /// Creates the motion standing at `progress` on [clock].
  this;

  static const double _step = 1 / 3;

  /// How far the fill travels from an empty bar to a full one, in logical
  /// pixels: how often a slow fill shows a step.
  ///
  /// Until the bar tells it, about a screen's length.
  double get travel => _travel;
  double _travel = 1000;
  set travel(double value) {
    if (value == _travel) return;
    _travel = value;
    changed();
  }

  /// The shortest change that shows or hides the fill, in seconds.
  static const double fadeDuration = 0.2;

  /// The fraction of the bar the fill covers.
  late final MotionValue<double> fraction = own(
    MotionValue<double>(
      _progress,
      restDistance: () => _step / math.max(1, travel),
    ),
  );

  /// The fill's opacity: 0 while the progress is 0.
  late final MotionValue<double> opacity = own(
    MotionValue<double>(
      _progress > 0 ? 1 : 0,
      converter: MotionConverter.opacity,
    ),
  );

  /// Changes the progress to [progress], moving there when [animated].
  void set(double progress, {required bool animated}) {
    final from = fraction.target;
    if (progress == from) return;
    final shows = progress > 0;
    final turns = shows != (from > 0);
    final t = clock.now;
    advance(t);
    if (!animated) {
      fraction.snap(t, progress);
      if (turns) opacity.snap(t, shows ? 1 : 0);
      return;
    }
    final seconds = (progress - from).abs();
    final curve = TimingCurve.linear(
      duration: turns ? math.max(seconds, fadeDuration) : seconds,
      additive: true,
    );
    fraction.animate(t, progress, animation: curve);
    if (turns) opacity.animate(t, shows ? 1 : 0, animation: curve);
  }

  /// Runs the progress from [from] to [to] at a constant speed over
  /// [seconds] from time [t], as a progress over a time interval does; the
  /// fill fades in over [fadeDuration] as it leaves 0 and out as it reaches
  /// it.
  void run(double t, double from, double to, double seconds) {
    advance(t);
    fraction.snap(t, from);
    opacity.snap(t, from > 0 ? 1 : 0);
    if (seconds <= 0) {
      fraction.snap(t, to);
      opacity.snap(t, to > 0 ? 1 : 0);
      return;
    }
    fraction.animate(t, to, animation: TimingCurve.linear(duration: seconds));
    final fade = math.min(fadeDuration, seconds);
    if (from <= 0 && to > 0) {
      opacity.animate(t, 1, animation: TimingCurve.linear(duration: fade));
    } else if (from > 0 && to <= 0) {
      opacity.animate(
        t,
        0,
        animation: TimingCurve.linear(duration: fade),
        delay: seconds - fade,
      );
    }
  }
}
