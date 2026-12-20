import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_interaction.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_values.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// A frame without the flex (`from`) and with it (`to`): what shows at a
/// point of `from` shows at the point the one affine map from `from` onto
/// `to` takes it to.
@internal
typedef MenuStretch = ({Rect from, Rect to});

/// The flex that moves nothing.
@internal
const MenuFlexShape noMenuFlex = MenuFlexShape(
  shift: Offset.zero,
  width: 0,
  height: 0,
);

/// The flex of [frame] under the scales and drifts [values] of a menu on
/// [side] (+1 below its button, -1 above it): the width scales about the
/// center, the height about the edge facing the button, which the vertical
/// drift moves; [noMenuFlex] at rest.
@internal
MenuFlexShape menuFlexOf(FlexValues values, Rect frame, double side) {
  final FlexValues(:scaleX, :scaleY, :driftX, :driftY) = values;
  if (scaleX == 1 && scaleY == 1 && driftX == 0 && driftY == 0) {
    return noMenuFlex;
  }
  final grow = frame.height * (scaleY - 1);
  return MenuFlexShape(
    shift: Offset(driftX, driftY + side * grow / 2),
    width: frame.width * (scaleX - 1),
    height: grow,
  );
}

/// [frame] moved by [flex].
@internal
Rect flexedRect(Rect frame, MenuFlexShape flex) => Rect.fromCenter(
  center: frame.center + flex.shift,
  width: frame.width + flex.width,
  height: frame.height + flex.height,
);

/// The stretch of [frame] by [flex], or null for [noMenuFlex].
@internal
MenuStretch? flexStretch(Rect frame, MenuFlexShape flex) {
  if (identical(flex, noMenuFlex)) return null;
  return (from: frame, to: flexedRect(frame, flex));
}

/// [position] taken by the affine map from [from] onto [to].
@internal
Offset mapPoint(Offset position, Rect from, Rect to) => Offset(
  to.left + (position.dx - from.left) * to.width / from.width,
  to.top + (position.dy - from.top) * to.height / from.height,
);

/// [rect] taken by the affine map of [stretch].
@internal
Rect stretchRect(Rect rect, MenuStretch stretch) {
  final from = stretch.from;
  final to = stretch.to;
  final sx = to.width / from.width;
  final sy = to.height / from.height;
  return Rect.fromLTWH(
    to.left + (rect.left - from.left) * sx,
    to.top + (rect.top - from.top) * sy,
    rect.width * sx,
    rect.height * sy,
  );
}

/// How much [stretch] scales along each axis; (1, 1) for none.
@internal
Offset stretchScale(MenuStretch? stretch) {
  if (stretch == null) return const Offset(1, 1);
  return Offset(
    stretch.to.width / stretch.from.width,
    stretch.to.height / stretch.from.height,
  );
}

/// Where a menu stretched by [menu] with a card on it stretched by [card]
/// has, unflexed, what it shows at [position].
@internal
Offset unflexPoint(Offset position, MenuStretch? menu, MenuStretch? card) {
  final inMenu = menu == null
      ? position
      : mapPoint(position, menu.to, menu.from);
  return card == null ? inMenu : mapPoint(inMenu, card.to, card.from);
}

/// Where a menu stretched by [menu] with a card on it stretched by [card]
/// shows what it has, unflexed, at [position]; the inverse of
/// [unflexPoint].
@internal
Offset flexPoint(Offset position, MenuStretch? menu, MenuStretch? card) {
  final shown = card == null
      ? position
      : mapPoint(position, card.from, card.to);
  return menu == null ? shown : mapPoint(shown, menu.from, menu.to);
}

/// The stretch of the open menu under a finger: four channels, the scale of
/// its width and height and the drifts of its center across and of its
/// edge facing the button, that chase the targets of the finger
/// ([MenuTuning.flexTargets]) on the flex spec's tracking spring while it
/// is down and return to rest on its scale spring after it lifts, each
/// changed target pushing them by the spec's retarget impulse
/// ([chaseFlexChannel]).
///
/// The flex sees every touch [MenuTuning.flexDelay] late. While a finger
/// is down, the pulse channel ([MenuTuning.flexPulseSpring]) steps on a
/// grid of its own from the touch-down ([MenuTuning.flexPulseRate]) and
/// its velocity sways the targets, until held still it can no longer move
/// the menu by [MenuTuning.flexPulseRest].
///
/// Positions are in the coordinates [frame] answers in.
@internal
final class MenuFlex(
  /// The measured behavior the flex reproduces.
  final MenuTuning tuning, {

  /// The menu's frame at rest.
  required final Rect Function() frame,

  /// +1 for a menu below its button, -1 above it.
  required final double Function() side,

  /// Whether the menu is open, read when a delayed touch comes due.
  required final bool Function() active,
}) extends Motion {
  /// Creates the flex of a menu at rest.
  this
    : _pulse = FlexPulse(
        tuning.flexPulseSpring,
        retargetStep: tuning.flexPulseRetargetStep,
      );

  static const _down = #down;
  static const _up = #up;
  static const _step = #step;

  double _rest() =>
      _touch == null ? MenuTuning.flexReturnRest : MenuTuning.flexPulseRest;

  late final _channels = FlexChannels(
    own,
    rest: _rest,
    extent: () {
      final size = frame().size;
      return math.max(size.width, size.height);
    },
  );
  final FlexPulse _pulse;
  _Touch? _touch;
  bool _pending = false;

  late final Spring _spring = tuning.flex.channelSpring;

  /// Whether a finger flexes the menu, or one that touched down is about
  /// to.
  bool get isTouched => _touch != null || _pending;

  /// What the pulse channel last published: its value and its velocity
  /// per second of its own clock.
  ({double value, double velocity}) get pulse =>
      (value: _pulse.value, velocity: _pulse.velocity);

  /// The scales and drifts of the flex at time [t].
  FlexValues valuesAt(double t) => _channels.valuesAt(t);

  /// A finger touched the menu at [position] at time [t]: the flex takes
  /// it up [MenuTuning.flexDelay] later, where UIKit resets the pulse
  /// channel without animation.
  void down(double t, Offset position) {
    unschedule(_up);
    unschedule(_step);
    _pending = true;
    at(t + tuning.flexDelay, (double s) {
      _pending = false;
      if (!active()) return;
      _pulse.snap(s);
      _touch = _Touch(position, s);
    }, slot: _down);
  }

  /// The finger moved to [position] at time [t].
  void move(double t, Offset position) {
    at(t + tuning.flexDelay, (double s) {
      final touch = _touch;
      if (touch == null || !active()) return;
      final before = _targetsOf(touch);
      touch.position = position;
      _chase(touch, s, before);
      _schedulePulse(touch, s);
    });
  }

  /// The finger lifted, or stopped flexing the menu, at time [t]: the flex
  /// takes it up [MenuTuning.flexDelay] later, where UIKit zeroes the
  /// pulse channel's velocity and sends the channels to rest on the flex
  /// spec's scale spring from their current values and velocities.
  void up(double t) {
    unschedule(_down);
    unschedule(_step);
    _pending = false;
    at(t + tuning.flexDelay, (double s) {
      if (_touch == null) return;
      _touch = null;
      _pulse.velocity = 0;
      _channels.chase(s, FlexInteraction.rest, _spring);
    }, slot: _up);
  }

  FlexValues _targetsOf(_Touch touch) {
    final rect = frame();
    final at = touch.position;
    final inside = Offset(
      at.dx.clamp(rect.left, rect.right),
      at.dy.clamp(rect.top, rect.bottom),
    );
    return tuning.flexTargets(
      translation: at - touch.origin,
      inBounds: inside - touch.origin,
      size: rect.size,
      velocity: _pulse.velocity,
      side: side(),
    );
  }

  /// Sends the targets of [touch] to the channels at time [t] on their
  /// tracking spring when they changed from [before].
  void _chase(_Touch touch, double t, FlexValues before) {
    final after = _targetsOf(touch);
    if (after == before) return;
    _channels.chase(t, after, _spring, tracking: true);
  }

  /// Makes sure the pulse channel steps after time [t] while the finger
  /// is down, on its grid from the touch-down, past the steps it took: far
  /// from zero, where rounding can count a step's own time one step short,
  /// a step never comes due again at once.
  void _schedulePulse(_Touch touch, double t) {
    if (touch.stepping) return;
    final period = 1 / tuning.flexPulseRate;
    final steps = math.max(
      touch.steps + 1,
      MotionLoop.wholeFrames(t - touch.start, tuning.flexPulseRate) + 1,
    );
    touch.steps = steps;
    final due = touch.start + steps * period;
    touch.stepping = true;
    at(due, (double s) {
      if (!identical(_touch, touch)) return;
      touch.stepping = false;
      final target = touch.position.dy - touch.origin.dy;
      final before = _targetsOf(touch);
      _pulse.step(s, target);
      _chase(touch, s, before);
      final reach = FlexInteraction.pulseReach(tuning.flex);
      if (!_pulse.holdsWithin(target, reach, MenuTuning.flexPulseRest)) {
        _schedulePulse(touch, s);
      }
    }, slot: _step);
  }
}

/// A finger flexing the open menu, as the flex sees it
/// [MenuTuning.flexDelay] after the touches.
class _Touch(
  /// Where the finger touched down.
  final Offset origin,

  /// When the flex saw the touch-down; the pulse channel steps from here.
  final double start,
) {
  this : position = origin;

  /// Where the finger is.
  Offset position;

  /// Whether a step of the pulse channel is pending.
  bool stepping = false;

  /// The grid step from [start] the pulse channel last stepped or waits
  /// for; 0 before its first.
  int steps = 0;
}

/// The open menu's pulse channel: a spring that runs on a clock of its own,
/// as UIKit's low refresh rate scope runs it
/// ([MenuTuning.flexPulseRate]).
///
/// [step] advances the spring by [retargetStep] seconds when the target
/// changed and by the time that passed otherwise, and publishes its value
/// and velocity, which hold until the next step.
@internal
class FlexPulse(
  Spring spring, {

  /// The spring time a step whose target changed advances the channel by.
  required final double retargetStep,
}) {
  /// Creates a pulse channel at rest on 0 on [spring].
  this : _channel = MotionValue<double>(0, spring: spring);

  final MotionValue<double> _channel;
  double _clock = 0;
  double _stepped = 0;

  /// The value the last step published.
  double get value => _channel.valueAt(_clock);

  /// The velocity the last step published, per second of the channel's
  /// own clock; UIKit zeroes it when the finger lifts, leaving the spring.
  double velocity = 0;

  /// Puts the channel at rest on 0 at motion time [t].
  void snap(double t) {
    _channel.snap(_clock, 0);
    _stepped = t;
    velocity = 0;
  }

  /// Steps the channel at motion time [t] toward [target] and publishes.
  void step(double t, double target) {
    final h = target != _channel.target ? retargetStep : t - _stepped;
    _channel.retarget(_clock, target);
    _clock += h;
    _stepped = t;
    velocity = _channel.velocityAt(_clock);
  }

  /// Whether, held at [target], the most the channel can still publish
  /// moves its reader by less than [rest]; [reach] is how far the reader
  /// moves per unit per second of published velocity.
  bool holdsWithin(double target, double reach, double rest) =>
      target == _channel.target &&
      (velocity.abs() + _channel.spring.omega * (value - target).abs()) *
              reach <
          rest;
}
