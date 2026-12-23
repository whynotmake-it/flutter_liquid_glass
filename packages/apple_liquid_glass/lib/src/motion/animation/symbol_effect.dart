import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/animation/keyframes.dart';
import 'package:apple_liquid_glass/src/motion/animation/motion.dart';
import 'package:apple_liquid_glass/src/motion/animation/pose.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Playback options for a [SymbolEffect] added to [SymbolEffectMotion].
///
/// UIKit: `SymbolEffectOptions`.
///
/// See also:
///
///  * [SymbolEffectMotion.add], which takes them.
///  * [SymbolEffectRepeat], how many times to play.
@immutable
final class const SymbolEffectOptions({
  /// Playback speed multiplier (`speed = 2` plays in half the time).
  final double speed = 1,

  /// How many times a discrete or cyclic effect plays, or null for the effect's
  /// own: a discrete effect once, a cyclic one until removed.
  ///
  /// An effect that holds a state ([ScaleSymbolEffect],
  /// [DisappearSymbolEffect]) does not repeat.
  final SymbolEffectRepeat? repeat,

  /// Whether state transitions (such as [ScaleSymbolEffect] or
  /// [DisappearSymbolEffect]) animate; note that discrete effects like
  /// [BounceSymbolEffect] still play in full when `animated` is false,
  /// matching UIKit.
  final bool animated = true,
}) {
  /// Creates symbol effect options.
  this : assert(speed > 0, 'speed must be positive');

  @override
  bool operator ==(Object other) =>
      other is SymbolEffectOptions &&
      other.speed == speed &&
      other.repeat == repeat &&
      other.animated == animated;

  @override
  int get hashCode => Object.hash(speed, repeat, animated);

  @override
  String toString() =>
      'SymbolEffectOptions(speed: $speed, repeat: $repeat, '
      'animated: $animated)';
}

/// How many times a discrete or cyclic [SymbolEffect] plays.
///
/// SwiftUI: `SymbolEffectOptions.RepeatBehavior`.
///
/// See also:
///
///  * [SymbolEffectOptions.repeat], where it is given.
///  * [SymbolEffect], what repeats.
@immutable
sealed class const SymbolEffectRepeat._() {
  /// Plays [count] cycles back to back.
  const factory SymbolEffectRepeat.times(int count) = _Times;

  /// Plays until the effect is removed.
  static const SymbolEffectRepeat forever = _Forever();
}

final class const _Times(final int count) extends SymbolEffectRepeat {
  this : assert(count >= 1, 'A repeat plays at least once.'), super._();

  @override
  bool operator ==(Object other) => other is _Times && other.count == count;

  @override
  int get hashCode => count.hashCode;

  @override
  String toString() => 'SymbolEffectRepeat.times($count)';
}

final class const _Forever() extends SymbolEffectRepeat {
  this : super._();

  @override
  String toString() => 'SymbolEffectRepeat.forever';
}

/// An SF Symbol-style animation effect played by [SymbolEffectMotion] and
/// `MotionSymbol`.
///
/// Fidelity: NEAR. Durations, peak amplitudes, and the queueing, stacking,
/// removal and completion rules match iOS 27
/// `UIImageView.addSymbolEffect(_:options:animated:)`. Between the peaks the
/// curves are approximated with cubic and eased keyframes.
///
/// Fitted to the iOS 27.2 simulator's frames (image symbols passport,
/// "Motion: symbol effects" and "Completion and removal").
///
/// See also:
///
///  * [SymbolEffectMotion], which plays effects.
///  * `MotionSymbol`, which shows them on a child.
///  * [SymbolEffectOptions], how an effect plays.
@immutable
sealed class const SymbolEffect() {
  /// Creates a symbol effect.
  this;

  _Play get _play;

  /// The length in seconds of one play of a one-shot effect, one turn of a
  /// repeating one, or the way in of a held one.
  double get cycleDuration;

  // A held effect's way back out when removed.
  double get _outDuration => cycleDuration;

  // The held effect an effect of this kind ends at once.
  Type? get _ends => null;

  // u runs from 0 to 1 through one cycle.
  MotionPose _poseAt(double u);
}

enum _Play() {
  /// One cycle, or a counted or endless run of them, queued after the one
  /// of its type still playing; [SymbolEffectMotion.removeAll] lets it
  /// finish.
  once,

  /// Cycles, endless or counted, replacing the run of its type.
  cycles,

  /// In, held while active, and out when removed, replacing the run of its
  /// type.
  held,
}

/// Direction of a [BounceSymbolEffect] or [ScaleSymbolEffect].
enum SymbolEffectDirection() {
  /// Scales upward (larger).
  up,

  /// Scales downward (smaller).
  down,
}

/// Bounces the symbol once: it grows, or shrinks, and springs back to its size
/// in 0.73 s (`BounceSymbolEffect`).
///
/// The timing and peaks of iOS 27, [cycleDuration] long: `up` grows,
/// undershoots and settles; `down` shrinks, overshoots and settles. Between the
/// peaks it moves on smooth cubic keyframes, an approximation.
///
/// Fitted to the iOS 27.2 simulator's frames (image symbols passport,
/// "Motion: symbol effects").
///
/// See also:
///
///  * [WiggleSymbolEffect], another discrete effect.
///  * [ScaleSymbolEffect], a scale that holds.
///  * [SymbolEffectMotion], which plays it.
@immutable
final class const BounceSymbolEffect({
  /// Whether the first peak scales up or down.
  final SymbolEffectDirection direction = SymbolEffectDirection.up,
}) extends SymbolEffect {
  /// Creates a bounce effect scaling [direction] (up by default).
  this;

  static const _cycle = 0.73;

  static const _upKeyframes = MotionKeyframes<double>(
    duration: _cycle,
    mode: KeyframeMode.cubic,
    stops: [
      KeyframeStop(0, 1),
      KeyframeStop(0.26 / _cycle, 1.246),
      KeyframeStop(0.50 / _cycle, 0.91),
      KeyframeStop(1, 1),
    ],
  );

  static const _downKeyframes = MotionKeyframes<double>(
    duration: _cycle,
    mode: KeyframeMode.cubic,
    stops: [
      KeyframeStop(0, 1),
      KeyframeStop(0.23 / _cycle, 0.754),
      KeyframeStop(0.45 / _cycle, 1.106),
      KeyframeStop(1, 1),
    ],
  );

  @override
  _Play get _play => _Play.once;

  @override
  double get cycleDuration => _cycle;

  @override
  MotionPose _poseAt(double u) {
    final kf = direction == SymbolEffectDirection.up
        ? _upKeyframes
        : _downKeyframes;
    return MotionPose(scale: kf.valueAt(u * _cycle));
  }

  @override
  bool operator ==(Object other) =>
      other is BounceSymbolEffect && other.direction == direction;

  @override
  int get hashCode => Object.hash(BounceSymbolEffect, direction);

  @override
  String toString() => 'BounceSymbolEffect(direction: $direction)';
}

/// Shakes the symbol once, sideways or up and down, until it dies down after
/// 0.97 s (`WiggleSymbolEffect`).
///
/// The timing and peaks of iOS 27, [cycleDuration] long: a sideways oscillation
/// that dies down to rest, through the peaks on smooth cubic keyframes (an
/// approximation).
///
/// Fitted to the iOS 27.2 simulator's frames (image symbols passport,
/// "Motion: symbol effects").
///
/// See also:
///
///  * [BounceSymbolEffect], another discrete effect.
///  * [RotateSymbolEffect], a full turn.
///  * [SymbolEffectMotion], which plays it.
@immutable
final class const WiggleSymbolEffect({
  /// Whether the oscillation is horizontal (true) or vertical (false).
  final bool horizontal = true,
}) extends SymbolEffect {
  /// Creates a wiggle effect (horizontal by default; vertical when
  /// [horizontal] is false).
  this;

  static const _cycle = 0.97;

  static const _keyframes = MotionKeyframes<double>(
    duration: _cycle,
    mode: KeyframeMode.cubic,
    stops: [
      KeyframeStop(0, 0),
      KeyframeStop(0.18 / _cycle, 0.05),
      KeyframeStop(0.365 / _cycle, -0.04),
      KeyframeStop(0.515 / _cycle, 0.025),
      KeyframeStop(0.72 / _cycle, -0.025),
      KeyframeStop(1, 0),
    ],
  );

  @override
  _Play get _play => _Play.once;

  @override
  double get cycleDuration => _cycle;

  @override
  MotionPose _poseAt(double u) {
    final v = _keyframes.valueAt(u * _cycle);
    return MotionPose(
      offsetFraction: horizontal ? Offset(v, 0) : Offset(0, v),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WiggleSymbolEffect && other.horizontal == horizontal;

  @override
  int get hashCode => Object.hash(WiggleSymbolEffect, horizontal);

  @override
  String toString() => 'WiggleSymbolEffect(horizontal: $horizontal)';
}

/// Turns the symbol around once, clockwise or the other way, in 2.02 s
/// (`RotateSymbolEffect`).
///
/// The turn runs over [cycleDuration] on [turn].
///
/// Fidelity: NEAR. It is within 3 degrees of the first four 72 degree marks iOS
/// 27 draws, and about 10 degrees short of the full turn where iOS completes
/// it.
///
/// Fitted to the iOS 27.2 simulator's frames (image symbols passport,
/// "Motion: symbol effects" and "Completion and removal").
///
/// See also:
///
///  * [WiggleSymbolEffect], another discrete effect.
///  * [BounceSymbolEffect], a bounce in scale.
///  * [SymbolEffectMotion], which plays it.
@immutable
final class const RotateSymbolEffect({
  /// Whether rotation runs clockwise (`+2*pi`) or counter-clockwise (`-2*pi`).
  final bool clockwise = true,
}) extends SymbolEffect {
  /// Creates a rotation effect (clockwise by default).
  this;

  /// The turn's progress over the cycle.
  static const Curve turn = Cubic(0.1, 0, 0.5, 1);

  @override
  _Play get _play => _Play.once;

  @override
  double get cycleDuration => 2.02;

  @override
  MotionPose _poseAt(double u) {
    final eased = turn.transform(u.clamp(0.0, 1.0));
    final angle = (clockwise ? 2 : -2) * math.pi * eased;
    return MotionPose(rotation: angle);
  }

  @override
  bool operator ==(Object other) =>
      other is RotateSymbolEffect && other.clockwise == clockwise;

  @override
  int get hashCode => Object.hash(RotateSymbolEffect, clockwise);

  @override
  String toString() => 'RotateSymbolEffect(clockwise: $clockwise)';
}

/// Grows or shrinks the symbol and holds it so until the effect is removed
/// (`ScaleSymbolEffect`).
///
/// It goes to [targetScale] over [cycleDuration] and returns to full size when
/// removed, as on iOS 27.
///
/// The ease-in-out to and from the held scale is an approximation.
///
/// Fitted to the iOS 27.2 simulator's frames (image symbols passport,
/// "Motion: symbol effects" and "Completion and removal").
///
/// See also:
///
///  * [BounceSymbolEffect], a scale that comes back by itself.
///  * [BreatheSymbolEffect], a scale that repeats.
///  * [SymbolEffectMotion.remove], which ends it.
@immutable
final class const ScaleSymbolEffect({
  /// Whether the symbol scales up or down.
  final SymbolEffectDirection direction = SymbolEffectDirection.up,
}) extends SymbolEffect {
  /// Creates an indefinite scale effect.
  this;

  /// The scale held while the effect is active.
  double get targetScale =>
      direction == SymbolEffectDirection.up ? 1.246 : 0.503;

  @override
  _Play get _play => _Play.held;

  @override
  double get cycleDuration => 0.27;

  @override
  double get _outDuration => 0.28;

  @override
  MotionPose _poseAt(double u) {
    final eased = Curves.easeInOut.transform(u.clamp(0.0, 1.0));
    return MotionPose(scale: 1 + (targetScale - 1) * eased);
  }

  @override
  bool operator ==(Object other) =>
      other is ScaleSymbolEffect && other.direction == direction;

  @override
  int get hashCode => Object.hash(ScaleSymbolEffect, direction);

  @override
  String toString() => 'ScaleSymbolEffect(direction: $direction)';
}

/// Swells the symbol to 1.2 times its size and back, over and over, until the
/// effect is removed (`BreatheSymbolEffect`).
///
/// The cycle of iOS 27, [cycleDuration] long: grows, holds, and eases back to
/// full size, on approximated ease curves.
///
/// Fitted to the iOS 27.2 simulator's frames (image symbols passport,
/// "Motion: symbol effects" and "Completion and removal").
///
/// See also:
///
///  * [PulseSymbolEffect], a repeating pulse of opacity.
///  * [ScaleSymbolEffect], a scale that holds.
@immutable
final class const BreatheSymbolEffect() extends SymbolEffect {
  /// Creates a repeating breathe effect.
  this;

  static const _cycle = 3.02;

  static const _keyframes = MotionKeyframes<double>(
    duration: _cycle,
    stops: [
      KeyframeStop(0, 1, curve: Curves.easeInOut),
      KeyframeStop(1.34 / _cycle, 1.20),
      KeyframeStop(1.68 / _cycle, 1.20, curve: Curves.easeInOut),
      KeyframeStop(1, 1),
    ],
  );

  @override
  _Play get _play => _Play.cycles;

  @override
  double get cycleDuration => _cycle;

  @override
  MotionPose _poseAt(double u) =>
      MotionPose(scale: _keyframes.valueAt(u * _cycle));

  @override
  bool operator ==(Object other) => other is BreatheSymbolEffect;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'BreatheSymbolEffect()';
}

/// Fades the symbol to [minOpacity] and back, over and over, until the effect
/// is removed (`PulseSymbolEffect`).
///
/// The cycle of iOS 27, [cycleDuration] long. The opacity dips to [minOpacity]
/// and returns smoothly, an approximation.
///
/// Measured on the iOS 27.2 simulator: the length of the cycle (image symbols
/// passport, "Completion and removal").
///
/// See also:
///
///  * [BreatheSymbolEffect], a repeating pulse of scale.
///  * [SymbolEffectMotion], which plays it.
@immutable
final class const PulseSymbolEffect({
  /// Minimum opacity at the trough of each pulse, approximated.
  final double minOpacity = 0.35,
}) extends SymbolEffect {
  /// Creates a repeating pulse effect.
  this
    : assert(
        minOpacity >= 0 && minOpacity <= 1,
        'minOpacity is an opacity, from 0 to 1',
      );

  @override
  _Play get _play => _Play.cycles;

  @override
  double get cycleDuration => 2.09;

  @override
  MotionPose _poseAt(double u) {
    final wave = (1 - math.cos(2 * math.pi * u.clamp(0.0, 1.0))) / 2;
    return MotionPose(opacity: 1 - (1 - minOpacity) * wave);
  }

  @override
  bool operator ==(Object other) =>
      other is PulseSymbolEffect && other.minOpacity == minOpacity;

  @override
  int get hashCode => Object.hash(PulseSymbolEffect, minOpacity);

  @override
  String toString() => 'PulseSymbolEffect(minOpacity: $minOpacity)';
}

// The scale a hidden symbol shrinks to and grows from, measured on iOS 27.
const double _hiddenScale = 0.78;

/// Hides the symbol: it shrinks a little as it fades out and stays hidden
/// (`DisappearSymbolEffect`).
///
/// The timing of iOS 27 ([cycleDuration]): shrinks to the hidden symbol's scale
/// while fading out. It eases in and out, an approximation.
///
/// Measured on the iOS 27.2 simulator: the duration and the scale (image
/// symbols passport, "Motion: symbol effects" and "Completion and removal").
///
/// See also:
///
///  * [AppearSymbolEffect], the way back.
///  * [SymbolEffectMotion], which plays it.
@immutable
final class const DisappearSymbolEffect() extends SymbolEffect {
  /// Creates a disappear effect.
  this;

  @override
  _Play get _play => _Play.held;

  @override
  double get cycleDuration => 0.21;

  @override
  MotionPose _poseAt(double u) {
    final eased = Curves.easeInOut.transform(u.clamp(0.0, 1.0));
    return MotionPose(
      scale: 1 + (_hiddenScale - 1) * eased,
      opacity: 1 - eased,
    );
  }

  @override
  bool operator ==(Object other) => other is DisappearSymbolEffect;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'DisappearSymbolEffect()';
}

/// Shows a hidden symbol: it fades in as it grows to its size
/// (`AppearSymbolEffect`).
///
/// The timing of iOS 27 ([cycleDuration]): grows from the hidden symbol's scale
/// to full size while fading in, easing in and out (an approximation).
///
/// Measured on the iOS 27.2 simulator: the duration and the scale (image
/// symbols passport, "Motion: symbol effects" and "Completion and removal").
///
/// See also:
///
///  * [DisappearSymbolEffect], the way out.
///  * [SymbolEffectMotion], which plays it.
@immutable
final class const AppearSymbolEffect() extends SymbolEffect {
  /// Creates an appear effect.
  this;

  @override
  _Play get _play => _Play.once;

  @override
  double get cycleDuration => 0.28;

  @override
  Type? get _ends => DisappearSymbolEffect;

  @override
  MotionPose _poseAt(double u) {
    final eased = Curves.easeInOut.transform(u.clamp(0.0, 1.0));
    return MotionPose(
      scale: _hiddenScale + (1 - _hiddenScale) * eased,
      opacity: eased,
    );
  }

  @override
  bool operator ==(Object other) => other is AppearSymbolEffect;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'AppearSymbolEffect()';
}

/// Pure motion engine scheduling and composing [SymbolEffect]s with
/// UIKit's exact queueing, concurrent stacking, and completion semantics.
///
/// - Adding the same discrete effect type while one is running **queues** it
///   back-to-back instead of restarting it.
/// - Different effect types **stack concurrently** (scales and opacities
///   multiply; offsets and rotations add).
/// - Removing a repeating effect (an indefinite one such as
///   [BreatheSymbolEffect], or a discrete one added with
///   [SymbolEffectRepeat.forever]) fires the removal completion
///   immediately with `isFinished = false`, lets the running cycle finish,
///   and fires the add completion with `isFinished = true` at cycle end.
/// - [removeAll] animates indefinite/disappear effects back and ends
///   repeating discrete ones at their cycle end, without aborting in-flight
///   discrete effects.
/// - An effect replaced or cut short before its completion fires it with
///   `isFinished = false`.
///
/// See also:
///
///  * `MotionSymbol`, which puts its pose on a child.
///  * [SymbolEffect], what it plays.
///  * [MotionPose], what it composes.
final class SymbolEffectMotion({super.clock}) extends Motion {
  /// Creates a symbol effect scheduler.
  this;

  final Map<Type, List<_Cycles>> _queues = {};
  final Map<Type, _Run> _running = {};

  late final ValueListenable<MotionPose> _pose = select((m) => m.pose);

  /// The composed pose, for a `MotionTransition`'s `pose`.
  ValueListenable<MotionPose> get poseListenable => _pose;

  /// The composed symbol pose at [now].
  MotionPose get pose => poseAt(now);

  /// The composed symbol pose at explicit time [t].
  MotionPose poseAt(double t) {
    var pose = MotionPose.identity;
    for (final queue in _queues.values) {
      pose = pose.compose(queue.first.poseAt(t));
    }
    for (final run in _running.values) {
      pose = pose.compose(run.poseAt(t));
    }
    return pose;
  }

  /// Adds [effect] at time [t] with [options] and optional [onComplete]
  /// (`isFinished` matches UIKit `UISymbolEffectCompletionContext.isFinished`).
  void add(
    double t,
    SymbolEffect effect, {
    SymbolEffectOptions options = const SymbolEffectOptions(),
    void Function(bool isFinished)? onComplete,
  }) {
    advance(t);
    if (effect._ends case final ended?) {
      _running.remove(ended)?.interrupt(removed: false);
    }
    final type = effect.runtimeType;
    final cycle = effect.cycleDuration / options.speed;
    int? cycles(int? byDefault) => switch (options.repeat) {
      null => byDefault,
      _Times(:final count) => count,
      _Forever() => null,
    };
    switch (effect._play) {
      case _Play.once:
        final queue = _queues.putIfAbsent(type, () => []);
        queue.add(
          _Cycles(
            effect,
            start: queue.isEmpty ? t : queue.last.end,
            cycle: cycle,
            count: cycles(1),
            onComplete: onComplete,
          ),
        );
      case _Play.cycles:
        _running[type]?.interrupt(removed: false);
        _running[type] = _Cycles(
          effect,
          start: t,
          cycle: cycle,
          count: cycles(null),
          onComplete: onComplete,
        );
      case _Play.held:
        assert(options.repeat == null, 'An effect that holds does not repeat.');
        _running[type]?.interrupt(removed: false);
        final held = _running[type] = _Held(
          effect,
          start: t,
          duration: options.animated ? cycle : 0,
          onAddComplete: onComplete,
        );
        if (!options.animated) held.completeAdd();
    }
    changed();
  }

  /// Removes an active effect of type [E] at time [t].
  ///
  /// If no effect of type [E] is active, invokes [onComplete] immediately with
  /// `false`. For repeating effects (indefinite ones such as
  /// [BreatheSymbolEffect], or discrete ones added with
  /// [SymbolEffectRepeat.forever]), invokes [onComplete] immediately with
  /// `false` and stops at the end of the current cycle (where the original
  /// add completion fires with `true`).
  void remove<E extends SymbolEffect>(
    double t, {
    bool animated = true,
    void Function(bool isFinished)? onComplete,
  }) {
    advance(t);
    switch (_running[E]) {
      case null:
        if (_stopRepeating(E, t)) changed();
        onComplete?.call(false);
      case final _Cycles cycles:
        onComplete?.call(false);
        cycles.stopAtCycleEnd(t);
        changed();
      case final _Held held when !animated:
        _running.remove(E);
        held.interrupt(removed: true);
        onComplete?.call(true);
        changed();
      case final _Held held:
        held.beginRemoval(t, onComplete: onComplete);
        changed();
    }
  }

  /// Removes all indefinite and disappear effects at [t], animating them back
  /// when [animated] is true, and ends repeating discrete effects at their
  /// cycle end.
  ///
  /// Other in-flight discrete effects continue to completion, matching UIKit's
  /// `removeAllSymbolEffects`.
  void removeAll(double t, {bool animated = true}) {
    advance(t);
    for (final type in _queues.keys) {
      _stopRepeating(type, t);
    }
    for (final type in List<Type>.of(_running.keys)) {
      switch (_running[type]!) {
        case final _Cycles cycles:
          cycles.stopAtCycleEnd(t);
        case final _Held held when !animated:
          _running.remove(type);
          held.interrupt(removed: true);
        case final _Held held:
          held.beginRemoval(t);
      }
    }
    changed();
  }

  bool _stopRepeating(Type type, double t) {
    final queue = _queues[type];
    if (queue == null) return false;
    var stopped = false;
    for (var i = 0; i < queue.length; i++) {
      if (queue[i].count == null && queue[i].stopAtCycleEnd(t)) {
        stopped = true;
        for (var j = i + 1; j < queue.length; j++) {
          queue[j].start = queue[j - 1].end;
        }
      }
    }
    return stopped;
  }

  // A completion may add or remove effects, so runs leave before their
  // completions fire.
  @override
  void didAdvance(double t) {
    if (!_dueAt(t)) return;
    for (final type in List<Type>.of(_queues.keys)) {
      final queue = _queues[type]!;
      while (queue.isNotEmpty && queue.first.dueAt(t)) {
        queue.removeAt(0).complete(finished: true);
      }
      if (queue.isEmpty) _queues.remove(type);
    }
    for (final type in List<Type>.of(_running.keys)) {
      final run = _running[type];
      if (run == null || !run.dueAt(t)) continue;
      if (run.leavesAt(t)) _running.remove(type);
      run.fireDue(t);
    }
  }

  bool _dueAt(double t) {
    for (final queue in _queues.values) {
      if (queue.first.dueAt(t)) return true;
    }
    for (final run in _running.values) {
      if (run.dueAt(t)) return true;
    }
    return false;
  }

  @override
  double? restTime([double? tolerance]) {
    final parts = super.restTime(tolerance);
    if (parts == null) return null;
    var end = parts;
    for (final queue in _queues.values) {
      end = math.max(end, queue.last.restTime);
    }
    for (final run in _running.values) {
      end = math.max(end, run.restTime);
    }
    return end;
  }

  @override
  bool restsAt(double t, [double? tolerance]) {
    if (!super.restsAt(t, tolerance)) return false;
    for (final queue in _queues.values) {
      if (t < queue.last.restTime) return false;
    }
    for (final run in _running.values) {
      if (t < run.restTime) return false;
    }
    return true;
  }

  @override
  double? wakeAt(double t) => restsAt(t) ? dueAfter(t) : null;
}

sealed class _Run(final SymbolEffect effect, {required var double start}) {
  MotionPose poseAt(double t);

  // When the run next stops changing: infinite while it plays on, negative
  // infinity while it holds.
  double get restTime;

  bool dueAt(double t);

  bool leavesAt(double t);

  void fireDue(double t);

  void interrupt({required bool removed});
}

final class _Cycles(
  super.effect, {
  required super.start,
  required final double cycle,
  required final int? count,
  required final void Function(bool isFinished)? onComplete,
}) extends _Run {
  double? _stopAt;
  bool _completed = false;

  double get end =>
      _stopAt ?? (count == null ? double.infinity : start + cycle * count!);

  @override
  double get restTime => end;

  bool stopAtCycleEnd(double t) {
    if (_stopAt != null) return false;
    final cycles = (math.max(0, t - start) / cycle).floor();
    _stopAt = start + (cycles + 1) * cycle;
    return true;
  }

  @override
  MotionPose poseAt(double t) {
    if (t <= start) return MotionPose.identity;
    if (t >= end) return effect._poseAt(1);
    return effect._poseAt(((t - start) / cycle) % 1.0);
  }

  @override
  bool dueAt(double t) => t >= end;

  @override
  bool leavesAt(double t) => dueAt(t);

  @override
  void fireDue(double t) => complete(finished: true);

  void complete({required bool finished}) {
    if (_completed) return;
    _completed = true;
    onComplete?.call(finished);
  }

  @override
  void interrupt({required bool removed}) => complete(finished: false);
}

final class _Held(
  super.effect, {
  required super.start,
  required double duration,
  required final void Function(bool isFinished)? onAddComplete,
}) extends _Run {
  this : _in = duration;

  final double _in;
  bool _addCompleted = false;
  bool _removing = false;
  double _removeStart = 0;
  double _removeFromProgress = 1;
  void Function(bool isFinished)? _onRemoveComplete;

  double get _out => effect._outDuration;

  @override
  double get restTime {
    if (_removing) return _removeStart + _out;
    if (_addCompleted) return double.negativeInfinity;
    return start + _in;
  }

  void completeAdd() {
    if (_addCompleted) return;
    _addCompleted = true;
    onAddComplete?.call(true);
  }

  /// Fires what is still owed when the effect leaves early: the add
  /// completion unfinished, and a removal under way as [removed].
  @override
  void interrupt({required bool removed}) {
    if (!_addCompleted) {
      _addCompleted = true;
      onAddComplete?.call(false);
    }
    final onRemove = _onRemoveComplete;
    _onRemoveComplete = null;
    onRemove?.call(removed);
  }

  void beginRemoval(double t, {void Function(bool isFinished)? onComplete}) {
    _removeFromProgress = _removing ? _outProgressAt(t) : _inProgressAt(t);
    _removing = true;
    _removeStart = t;
    if (onComplete != null) {
      final previous = _onRemoveComplete;
      _onRemoveComplete = onComplete;
      previous?.call(false);
    }
  }

  double _outProgressAt(double t) {
    final out = _out;
    if (out <= 0) return 0;
    final frac = ((t - _removeStart) / out).clamp(0.0, 1.0);
    return _removeFromProgress * (1 - frac);
  }

  double _inProgressAt(double t) {
    if (_in <= 0) return 1;
    return ((t - start) / _in).clamp(0.0, 1.0);
  }

  @override
  MotionPose poseAt(double t) =>
      effect._poseAt(_removing ? _outProgressAt(t) : _inProgressAt(t));

  bool _addDueAt(double t) => !_addCompleted && t >= start + _in;

  @override
  bool dueAt(double t) => _addDueAt(t) || leavesAt(t);

  @override
  bool leavesAt(double t) => _removing && t >= _removeStart + _out;

  @override
  void fireDue(double t) {
    if (_addDueAt(t)) completeAdd();
    if (leavesAt(t)) {
      final onRemove = _onRemoveComplete;
      _onRemoveComplete = null;
      onRemove?.call(true);
    }
  }
}
