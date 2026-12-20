import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/steps_apart.dart';
import 'package:flutter/animation.dart';
import 'package:meta/meta.dart';

/// UIKit's refresh control as the content is pulled, refreshes and ends.
///
/// Pulled, its eight ticks come in one by one clockwise from 12 o'clock: the
/// control's [opacity] follows the pull alone ([revealOf], an ease in and out
/// from [revealFrom] to the full pull of the scroll view, [fullPullFor]), and
/// tick i takes `1 + i x (opacity - 1)` of it. At the trigger the ticks turn
/// the control's refreshing color and settle, on a critically damped spring of
/// omega 8.86, to a tail: tick i at `0.08 x i`. The ticks jump 45 degrees
/// clockwise every 0.125 s, a turn a second, over a wind-up of half a turn on
/// the same spring. At the end the jumps stop and the ticks turn smoothly on to
/// the next half turn in 0.3 s; an end while the finger still holds the pull
/// leaves them jumping until the control hides.
///
/// Measured: the trigger distance, the reveal and the wind-up's half turn
/// (refresh-control passport, "Trigger distance, reveal and wind-up"). Fitted
/// to real drags on the iOS 27.2 simulator: the spin, the end (the same
/// passport, "The reveal and the spin: the animations") and the stiffness of
/// the tail and the wind-up ([RefreshMotionInternal.tailSpring]).
///
/// See also:
///
///  * `GlassSliverRefreshControl`, the widget that runs it.
final class RefreshMotion({super.clock}) extends Motion {
  /// Creates the motion of a control at rest, stepped by [clock] or the
  /// ambient one.
  this;

  /// The pull, in points, below which the control counts as not showing:
  /// the ticks begin to show past it, and an ending control hides once no
  /// more of it shows.
  static const double revealFrom = 5;

  /// How far the content is pulled when a refresh starts, in a scroll view
  /// [height] points tall whose control has a title [title] points tall, or
  /// none: half the height, at most the full pull ([fullPullFor]). 173.1 in
  /// the 874 point window without a title.
  static double triggerPullFor(double height, {double title = 0}) =>
      math.min((height / 2).roundToDouble(), fullPullFor(height, title: title));

  /// The pull at which the control shows whole, in a scroll view [height]
  /// points tall with a title [title] points tall: (title + 100) x 1.125 x
  /// the height, at least 372, over 568.
  static double fullPullFor(double height, {double title = 0}) =>
      (title + 100) * 1.125 * math.max(height, 372) / 568;

  /// How much each tick behind the head adds to the tail.
  static const double tailStep = 0.08;

  /// The steps of a turn.
  static const int steps = 8;

  /// The seconds of a turn.
  static const double turn = 1;

  /// The half turn the ticks wind up by, in turns (179.43 degrees).
  static const double windUpTurns = 179.43 / 360;

  /// The smooth turn at the end, in seconds.
  static const double endDuration = 0.3;

  /// The opacity of the control at a [pull] in points, whole at the [full]
  /// pull: an ease in and out over the pull past [revealFrom].
  static double revealOf(double pull, {required double full}) =>
      Curves.easeInOut.transform(
        ((pull - revealFrom) / (full - revealFrom)).clamp(0, 1),
      );

  late final _opacity = own(MotionValue<double>(0));
  late final _color = own(MotionValue<double>(1));
  late final _offset = own(MotionValue<double>(-1));
  late final _windUp = own(MotionValue<double>(0));
  late final _ending = own(MotionValue<double>(0));
  late final _spin = own(_SpinLoop());

  bool _refreshing = false;
  bool _ended = false;

  /// Whether the control refreshes: the ticks show the control's color.
  bool get refreshing => _refreshing;

  /// The control's opacity.
  double get opacity => _opacity.value;

  /// How opaque tick [i] draws, of the control's opacity and its color,
  /// counting clockwise from the tick the turn starts at.
  double tickOpacity(int i) => (_color.value + i * _offset.value).clamp(0, 1);

  /// How far the ticks have turned clockwise, in turns.
  double get rotation => _windUp.value + (_ended ? _ending.value : _spin.turns);

  /// Follows a pull of [pull] points while the control does not refresh,
  /// whole at the [full] pull.
  void pull(double pull, {required double full}) {
    if (_refreshing) return;
    final reveal = revealOf(pull, full: full);
    final t = now;
    _opacity.snap(t, reveal);
    _color.snap(t, 1);
    _offset.snap(t, reveal - 1);
  }

  /// Starts the refresh at [t].
  void trigger(double t) {
    _refreshing = true;
    _ended = false;
    _opacity.snap(t, 1);
    const spring = RefreshMotionInternal.tailSpring;
    _color.retarget(t, 0, spring: spring);
    _offset.retarget(t, tailStep, spring: spring);
    _windUp.retarget(t, windUpTurns, spring: spring);
    _spin.begin(t);
  }

  /// Ends the refresh at [t]: the ticks turn on to the next half turn, or,
  /// while the finger still holds the pull ([held]), spin on until [reset]
  /// hides the control, as UIKit's do.
  void end(double t, {bool held = false}) {
    if (!_refreshing || held) return;
    final from = _spin.turns;
    _spin.stop();
    _ended = true;
    final to = from + (0.5 - from % 0.5);
    _ending.snap(t, from);
    _ending.animate(
      t,
      to,
      animation: const TimingCurve.easeInOut(duration: endDuration),
    );
  }

  /// Puts the control back at rest, hidden, its ticks turned back to where
  /// a pull reveals them.
  void reset() {
    _refreshing = false;
    _ended = false;
    _spin
      ..stop()
      ..turns = 0;
    final t = now;
    _opacity.snap(t, 0);
    _color.snap(t, 1);
    _offset.snap(t, -1);
    _windUp.snap(t, 0);
    _ending.snap(t, 0);
  }
}

/// Package-internal members of [RefreshMotion].
@internal
extension RefreshMotionInternal on RefreshMotion {
  /// The spring of the tail and the wind-up: stiffness 78.49, critically
  /// damped.
  ///
  /// Fitted to one measured run (refresh-control passport, "Wind-up, end, tint,
  /// titles and other hosts"), near UIKit's law, which sets the stiffness from
  /// the scroll's vertical velocity at the trigger, clamp(48.333 x |velocity|,
  /// 5, 150) (the same passport, "Trigger distance, reveal and wind-up"). That
  /// law, and the trigger haptic's intensity it sets, 0.85 + 0.15 x stiffness /
  /// 150, wait on the passport's open item: the velocity's unit.
  static const tailSpring = Spring.response(
    2 * math.pi / 8.86,
    dampingRatio: 1,
  );
}

final class _SpinLoop() extends MotionLoop with StepsApart {
  this : super(frameRate: RefreshMotion.steps / RefreshMotion.turn);

  double _start = 0;
  bool _spinning = false;
  double turns = 0;

  void begin(double t) {
    _start = t;
    _spinning = true;
    turns = 0;
    wake(t);
  }

  void stop() => _spinning = false;

  @override
  bool step(double t) {
    if (!_spinning) return false;
    final steps = MotionLoop.wholeFrames(t - _start, frameRate);
    turns = steps / RefreshMotion.steps;
    return true;
  }
}
