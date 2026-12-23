import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion/animation/clock.dart';
import 'package:apple_liquid_glass/src/motion/animation/converter.dart';
import 'package:apple_liquid_glass/src/motion/animation/listen.dart';
import 'package:apple_liquid_glass/src/motion/animation/part.dart';
import 'package:apple_liquid_glass/src/motion/animation/tracker.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// How a [MotionKeyframes] sequence interpolates between consecutive stops.
///
/// UIKit: `CAAnimationCalculationMode` (`linear`, `discrete`, `cubic`).
enum KeyframeMode() {
  /// Interpolates linearly (or with each stop's [KeyframeStop.curve]) between
  /// consecutive stops.
  linear,

  /// Holds each stop's value until the normalized time reaches the next stop.
  discrete,

  /// Passes a smooth Catmull-Rom cubic spline through the stops.
  cubic,
}

/// A single stop in a [MotionKeyframes] sequence.
///
/// See also:
///
///  * [MotionKeyframes], the sequence it belongs to.
///  * [KeyframeValue], which plays the sequence.
@immutable
final class const KeyframeStop<T>(
  /// Normalized position in the cycle, `0..1`.
  final double time,

  /// The value at [time].
  final T value, {

  /// Optional easing curve for the segment leaving this stop toward the next.
  final Curve? curve,
}) {
  /// Creates a stop at normalized [time] in `0..1` with [value].
  ///
  /// When [MotionKeyframes.mode] is [KeyframeMode.linear], [curve] eases the
  /// segment from this stop to the next stop (linear when null).
  this : assert(time >= 0 && time <= 1, 'stop time must be in 0..1');

  @override
  bool operator ==(Object other) =>
      other is KeyframeStop<T> &&
      other.time == time &&
      other.value == value &&
      other.curve == curve;

  @override
  int get hashCode => Object.hash(time, value, curve);

  @override
  String toString() =>
      'KeyframeStop<$T>($time, $value'
      '${curve != null ? ', curve: $curve' : ''})';
}

/// A declarative keyframe timeline of values of type [T] over [duration]
/// seconds per cycle.
///
/// UIKit: `CAKeyframeAnimation` / `UIView.animateKeyframes`.
/// SwiftUI: `KeyframeTrack`.
///
/// See also:
///
///  * [KeyframeStop], one of its stops.
///  * [KeyframeValue], which plays it on a clock.
@immutable
final class const MotionKeyframes<T>({
  /// Duration of one forward cycle, in seconds.
  required final double duration,

  /// Ordered keyframe stops with times in `0..1`.
  required final List<KeyframeStop<T>> stops,

  /// How consecutive stops are joined.
  final KeyframeMode mode = KeyframeMode.linear,

  /// Whole-cycle timing function applied to normalized cycle progress
  /// (defaults to linear; `UIView.animateKeyframes` uses ease-in-out).
  final Curve curve = Curves.linear,

  /// Number of cycles to play, or [double.infinity] to repeat forever.
  final double repeatCount = 1,

  /// Whether odd cycles play backward from `1` to `0`.
  final bool autoreverses = false,

  /// Optional converter used to interpolate [T] components; defaults to
  /// `MotionConverter.of<T>()` for non-discrete modes.
  final MotionConverter<T>? converter,
}) {
  /// Creates a keyframe sequence over [duration] seconds per cycle.
  this
    : assert(duration > 0, 'duration must be positive'),
      assert(repeatCount > 0, 'repeatCount must be positive');

  /// Total duration across all cycles, or [double.infinity] when repeating
  /// indefinitely.
  double get totalDuration =>
      repeatCount.isInfinite ? double.infinity : duration * repeatCount;

  double _progressAt(double elapsed) {
    if (elapsed <= 0) return 0;
    final total = totalDuration;
    final clamped = elapsed >= total ? total : elapsed;
    final rawCycles = clamped / duration;
    final double cycleFraction;
    final int cycleIndex;
    if (!repeatCount.isInfinite && clamped >= total) {
      cycleIndex = repeatCount.ceil() - 1;
      final remainder = repeatCount - repeatCount.floor();
      cycleFraction = remainder > 0 ? remainder : 1.0;
    } else {
      cycleIndex = rawCycles.floor();
      cycleFraction = rawCycles - cycleIndex;
    }
    final directed = _reversedIn(cycleIndex)
        ? 1.0 - cycleFraction
        : cycleFraction;
    return curve.transform(directed.clamp(0.0, 1.0));
  }

  bool _reversedIn(int cycle) => autoreverses && cycle.isOdd;

  bool get _steps =>
      mode == KeyframeMode.discrete &&
      identical(curve, Curves.linear) &&
      stops.length > 1;

  // Played backwards, a stop's value holds through its own time and changes
  // just after it, so a step at [elapsed] itself is still due.
  double? _nextStepAfter(double elapsed) {
    final total = totalDuration;
    if (elapsed >= total) return null;
    final cycles = elapsed / duration;
    final cycle = cycles.floor();
    final into = cycles - cycle;
    final reversed = _reversedIn(cycle);
    var next = 1.0;
    for (var i = 1; i < stops.length; i++) {
      final at = reversed ? 1 - stops[i].time : stops[i].time;
      if ((reversed ? at >= into : at > into) && at < next) next = at;
    }
    return math.min((cycle + next) * duration, total);
  }

  /// Evaluates the sequence at [elapsed] seconds since start.
  T valueAt(double elapsed) {
    if (stops.isEmpty) {
      throw StateError('MotionKeyframes requires at least one stop.');
    }
    if (stops.length == 1) return stops.first.value;
    final u = _progressAt(elapsed);
    if (u <= stops.first.time) return stops.first.value;
    if (u >= stops.last.time) return stops.last.value;

    var index = 0;
    for (var i = 0; i < stops.length - 1; i++) {
      if (u >= stops[i].time) {
        index = i;
      } else {
        break;
      }
    }

    if (mode == KeyframeMode.discrete) {
      return stops[index].value;
    }

    final a = stops[index];
    final b = stops[index + 1];
    final span = b.time - a.time;
    final local = span <= 0 ? 1.0 : ((u - a.time) / span).clamp(0.0, 1.0);
    final conv = converter ?? MotionConverter.of<T>();
    final n = conv.dimensions;

    if (mode == KeyframeMode.linear) {
      final eased = a.curve?.transform(local) ?? local;
      final va = Float64List(n);
      final vb = Float64List(n);
      final out = Float64List(n);
      conv.write(a.value, va);
      conv.write(b.value, vb);
      for (var i = 0; i < n; i++) {
        out[i] = va[i] + (vb[i] - va[i]) * eased;
      }
      return conv.read(out);
    }

    final prev = stops[index > 0 ? index - 1 : index];
    final next = stops[index + 2 < stops.length ? index + 2 : index + 1];
    final p0 = Float64List(n);
    final p1 = Float64List(n);
    final p2 = Float64List(n);
    final p3 = Float64List(n);
    final out = Float64List(n);
    conv.write(prev.value, p0);
    conv.write(a.value, p1);
    conv.write(b.value, p2);
    conv.write(next.value, p3);

    final t = local;
    final t2 = t * t;
    final t3 = t2 * t;
    final h00 = 2 * t3 - 3 * t2 + 1;
    final h10 = t3 - 2 * t2 + t;
    final h01 = -2 * t3 + 3 * t2;
    final h11 = t3 - t2;

    for (var i = 0; i < n; i++) {
      final m1 = index > 0 ? 0.5 * (p2[i] - p0[i]) : (p2[i] - p1[i]);
      final m2 = index + 2 < stops.length
          ? 0.5 * (p3[i] - p1[i])
          : (p2[i] - p1[i]);
      out[i] = h00 * p1[i] + h10 * m1 + h01 * p2[i] + h11 * m2;
    }
    return conv.read(out);
  }

  @override
  bool operator ==(Object other) =>
      other is MotionKeyframes<T> &&
      other.duration == duration &&
      listEquals(other.stops, stops) &&
      other.mode == mode &&
      other.curve == curve &&
      other.repeatCount == repeatCount &&
      other.autoreverses == autoreverses &&
      other.converter == converter;

  @override
  int get hashCode => Object.hash(
    duration,
    Object.hashAll(stops),
    mode,
    curve,
    repeatCount,
    autoreverses,
    converter,
  );

  @override
  String toString() =>
      'MotionKeyframes<$T>(duration: $duration, stops: ${stops.length}, '
      'mode: $mode)';
}

/// A live [MotionPart] and [ValueListenable] playing a [MotionKeyframes]
/// sequence on a [MotionClock] or owning `Motion`.
///
/// See also:
///
///  * [MotionKeyframes], the timeline it plays.
///  * `MotionValue`, a value that moves to a target instead.
final class KeyframeValue<T>({
  required var MotionKeyframes<T> _keyframes,
  MotionClock? clock,
  var bool _playing = true,
  var double _startTime = 0,
}) extends MotionPart implements ValueListenable<T>, RenderListenable {
  /// Creates a player of `keyframes`.
  ///
  /// When `playing` is true (default), playback begins at `startTime`, a time
  /// of the clock, 0 by default: a sequence made when the clock is past its end
  /// is over already. Give the clock's time, or call [play] with it.
  this : _givenClock = clock;

  final MotionClock? _givenClock;
  _KeyframePublisher<T>? _publisher;

  double _pausedElapsed = 0;

  /// The active keyframe sequence.
  MotionKeyframes<T> get keyframes => _keyframes;

  /// The clock driving playback when listened to.
  @override
  MotionClock get clock => _givenClock ?? ownerClock;

  /// Whether the sequence is currently playing.
  bool get isPlaying => _playing;

  /// Starts or restarts playback at [t] (plus optional [delay] seconds),
  /// optionally replacing [keyframes].
  void play(
    double t, {
    MotionKeyframes<T>? keyframes,
    double delay = 0,
  }) {
    if (keyframes != null) _keyframes = keyframes;
    _playing = true;
    _startTime = t + delay;
    _pausedElapsed = 0;
    _afterCommand();
  }

  /// Pauses playback at [t], freezing the elapsed progress.
  void pause(double t) {
    if (!_playing) return;
    _pausedElapsed = math.max(0, t - _startTime);
    _playing = false;
    _afterCommand();
  }

  /// Resumes playback from the paused position at [t].
  void resume(double t) {
    if (_playing) return;
    _playing = true;
    _startTime = t - _pausedElapsed;
    _afterCommand();
  }

  /// Resets the sequence to `elapsed = 0` at [t] (staying playing or paused).
  void reset(double t) {
    _startTime = t;
    _pausedElapsed = 0;
    _afterCommand();
  }

  /// Seeks the sequence to [elapsed] seconds at time [t].
  void seek(double t, double elapsed) {
    final clamped = elapsed < 0 ? 0.0 : elapsed;
    _pausedElapsed = clamped;
    _startTime = t - clamped;
    _afterCommand();
  }

  double _elapsedAt(double t) =>
      _playing ? math.max(0, t - _startTime) : _pausedElapsed;

  /// The value at time [t].
  T valueAt(double t) => _keyframes.valueAt(_elapsedAt(t));

  /// The current value at the clock's time.
  @override
  T get value {
    ReadTracker.read(this);
    return valueAt(clock.now);
  }

  @override
  void addListener(VoidCallback listener) {
    final publisher = _publisher ??= _KeyframePublisher<T>(this);
    publisher.addListener(listener);
    if (_playing) publisher.stepOn(clock);
  }

  @override
  void removeListener(VoidCallback listener) =>
      _publisher?.removeListener(listener);

  @override
  void addRenderListener(VoidCallback listener) {
    final publisher = _publisher ??= _KeyframePublisher<T>(this);
    publisher.addRenderListener(listener);
    if (_playing) publisher.stepOn(clock);
  }

  @override
  void removeRenderListener(VoidCallback listener) =>
      _publisher?.removeRenderListener(listener);

  void _afterCommand() {
    changed();
    if (_publisher case final publisher? when publisher.hasListeners) {
      publisher.stepOn(clock);
    }
  }

  @override
  double? restTime([double? tolerance]) {
    if (!_playing) return double.negativeInfinity;
    return _endTime;
  }

  /// When the run ends, infinity for one that repeats forever.
  double get _endTime => _startTime + _keyframes.totalDuration;

  /// A discrete sequence on a linear curve rests between its steps:
  /// [dueAfter] is its next step.
  @override
  bool restsAt(double t, [double? tolerance]) {
    if (!_playing) return true;
    if (t < _startTime) return true;
    if (t >= _endTime) return true;
    return _keyframes._steps;
  }

  @override
  void restFrom(double t) {
    final end = _endTime;
    if (!_playing || end.isInfinite || t < end) return;
    _pausedElapsed = _keyframes.totalDuration;
    _playing = false;
  }

  @override
  double? dueAfter(double t) {
    if (!_playing) return null;
    if (_startTime > t) return _startTime;
    if (!_keyframes._steps) return null;
    final step = _keyframes._nextStepAfter(t - _startTime);
    return step == null ? null : _startTime + step;
  }
}

final class _KeyframePublisher<T>(final KeyframeValue<T> _host)
    extends ClockPublisher {
  this : super('while notifying a KeyframeValue listener');

  double? _wakeTime;

  @override
  double? get wakeTime => _wakeTime;

  @override
  bool stepTo(double time) {
    if (!_host._playing) {
      _wakeTime = null;
      return false;
    }
    final end = _host._endTime;
    if (time < end) {
      _wakeTime = _host.wakeAt(time);
      return true;
    }
    _wakeTime = null;
    _host.restFrom(end);
    return false;
  }
}
