import 'package:flutter/foundation.dart';

/// A piecewise-linear map of a progress: [from] up to [start], [to] from [end]
/// on, a straight line between.
///
/// A fade that runs over part of a presentation's progress.
///
/// ```dart
/// const rows = Ramp(from: 0, to: 1, start: 0.4, end: 0.9);
/// final opacity = rows.at(presence.progress);
/// ```
///
/// Flutter: an `Interval` curve under a `Tween` from [from] to [to].
///
/// See also:
///
///  * `RubberBand`, a map that resists past a range.
///  * `Interval`, the curve it resembles.
@immutable
final class const Ramp({
  /// The value at and before [start].
  final double from = 0,

  /// The value at and after [end].
  final double to = 1,

  /// The progress where the ramp leaves [from].
  final double start = 0,

  /// The progress where the ramp reaches [to].
  final double end = 1,
}) {
  /// Creates a ramp from [from] at [start] to [to] at [end].
  ///
  /// [start] may be past [end]: the ramp then runs backwards in progress.
  this;

  /// The value at [progress]; [from] for a ramp with no span.
  double at(double progress) =>
      from + (to - from) * fraction(progress, start, end);

  /// How far [value] has come from [start] to [end], from 0 to 1; 0 when
  /// they meet.
  static double fraction(double value, double start, double end) {
    final span = end - start;
    if (span.abs() < 1e-6) return 0;
    return ((value - start) / span).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) =>
      other is Ramp &&
      other.from == from &&
      other.to == to &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(from, to, start, end);

  @override
  String toString() => 'Ramp(from: $from, to: $to, start: $start, end: $end)';
}
