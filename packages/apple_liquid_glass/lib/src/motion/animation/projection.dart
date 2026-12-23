import 'package:flutter/foundation.dart';
import 'package:meta/meta.dart';

/// `UIScrollView.DecelerationRate.normal`: the share of its speed a flick
/// keeps each millisecond.
@internal
const double normalDecelerationRate = 0.998;

/// Direction along an axis in which a [ProjectionExit] triggers.
enum ProjectionDirection() {
  /// Triggers past [ProjectionExit.threshold] toward larger positions (`+1`).
  forward,

  /// Triggers past [ProjectionExit.threshold] toward smaller positions (`-1`).
  backward,
}

/// Where a release lands and what it does there: the position plus the
/// velocity times [lookahead], an exit it takes (a sheet's dismiss, a
/// page's pop) or the stop it settles on.
///
/// ```dart
/// final dismiss = ProjectionExit(threshold: hidden / 2, flickVelocity: 1000);
/// if (Projection.fast.exitFor(offset, velocity, [dismiss]) != null) {
///   dismissSheet();
/// } else {
///   final detent = Projection.fast.stopIndexFor(
///     offset,
///     velocity,
///     detents,
///     stepVelocity: 1000,
///   );
///   settleAt(detents[detent]);
/// }
/// ```
///
/// UIKit: the `project(initialVelocity:decelerationRate:)` of Apple's
/// fluid interfaces talk at a `UIScrollView.DecelerationRate`. Flutter: a
/// `FrictionSimulation`'s `finalX`.
///
/// See also:
///
///  * [ProjectionExit], a way out of a release.
///  * `ScrollDeceleration`, which plays the deceleration frame by frame.
///  * `RubberBand`, for a drag past the ends.
@immutable
final class const Projection({
  /// How many seconds of the release velocity the landing adds.
  ///
  /// A time, not a deceleration rate: [Projection.normal] and
  /// [Projection.fast] are UIKit's two rates turned into it.
  required final double lookahead,

  /// The shortest projected travel that counts.
  final double minDistance = 0,

  /// The slowest release, in units a second, that projects at all.
  final double minSpeed = 0,
}) {
  /// Creates a projection [lookahead] seconds ahead; a release slower than
  /// [minSpeed], or whose projected travel is shorter than [minDistance],
  /// lands where it is.
  this;

  /// The `project()` of Apple's fluid interfaces talk at
  /// `UIScrollView.DecelerationRate.normal`: about 0.499 s of the velocity
  /// ahead.
  ///
  /// Not where a scroll view comes to rest: it stops short of this by its
  /// stop speed times the same time, about 5 points (see
  /// `ScrollDeceleration.landingOffset`, measured on the iOS 27.2 simulator).
  static const Projection normal = Projection(
    lookahead: normalDecelerationRate / (1000 * (1 - normalDecelerationRate)),
  );

  /// Where a flick slowing at `UIScrollView.DecelerationRate.fast` comes to
  /// rest: 0.099 s of its velocity ahead, `0.99 / (1 - 0.99) / 1000`, kept
  /// as a literal since that quotient in doubles falls short of it.
  ///
  /// UIKit projects a sheet's release to its detent this far, a zoomed
  /// page's dismissal and a stepped slider's stop.
  ///
  /// Measured (navigation pages passport, "Zoom interactive dismiss"; sheets
  /// passport, "Spec - release").
  static const Projection fast = Projection(lookahead: 0.099);

  /// A copy with the given fields replaced.
  Projection copyWith({
    double? lookahead,
    double? minDistance,
    double? minSpeed,
  }) => Projection(
    lookahead: lookahead ?? this.lookahead,
    minDistance: minDistance ?? this.minDistance,
    minSpeed: minSpeed ?? this.minSpeed,
  );

  /// Where a release at [position] moving at [velocity] lands.
  double landing(double position, double velocity) {
    if (velocity.abs() < minSpeed) return position;
    final ahead = velocity * lookahead;
    return ahead.abs() < minDistance ? position : position + ahead;
  }

  /// The first of [exits], in order, that a release at [position] moving at
  /// [velocity] takes, judged where it lands ([landing]); null when it takes
  /// none.
  ProjectionExit? exitFor(
    double position,
    double velocity,
    List<ProjectionExit> exits,
  ) {
    final lands = landing(position, velocity);
    for (final exit in exits) {
      if (exit.passes(lands, velocity)) return exit;
    }
    return null;
  }

  /// The index in [stops] of the stop a release at [position] moving at
  /// [velocity] settles on: the stop nearest its [landing], the lower index
  /// on a tie.
  ///
  /// From [stepVelocity] on, a release whose landing picks the stop nearest
  /// [position] goes one stop on in the velocity's direction, where there is
  /// one, when it is at that stop or past it that way: a flick never settles
  /// where it started. The step takes [stops] in ascending order.
  ///
  /// Throws an [ArgumentError] when [stops] is empty.
  int stopIndexFor(
    double position,
    double velocity,
    List<double> stops, {
    double? stepVelocity,
  }) {
    if (stops.isEmpty) {
      throw ArgumentError.value(stops, 'stops', 'a release needs a stop');
    }
    var best = _nearest(stops, landing(position, velocity));
    if (stepVelocity != null && velocity.abs() >= stepVelocity) {
      final from = _nearest(stops, position);
      final up = velocity > 0;
      final away = up ? position >= stops[from] : position <= stops[from];
      final next = from + (up ? 1 : -1);
      if (best == from && away && next >= 0 && next < stops.length) {
        best = next;
      }
    }
    return best;
  }

  static int _nearest(List<double> stops, double to) {
    var best = 0;
    for (var i = 1; i < stops.length; i++) {
      if ((stops[i] - to).abs() < (stops[best] - to).abs()) best = i;
    }
    return best;
  }

  @override
  bool operator ==(Object other) =>
      other is Projection &&
      other.lookahead == lookahead &&
      other.minDistance == minDistance &&
      other.minSpeed == minSpeed;

  @override
  int get hashCode => Object.hash(lookahead, minDistance, minSpeed);

  @override
  String toString() =>
      'Projection(lookahead: $lookahead, minDistance: $minDistance, '
      'minSpeed: $minSpeed)';
}

/// A way out of a release: a landing past [threshold] in [direction], or a
/// flick that way faster than [flickVelocity].
///
/// See also:
///
///  * [Projection.exitFor], which picks the exit a release takes.
@immutable
final class const ProjectionExit({
  /// The landing past which the release exits.
  required final double threshold,

  /// The direction of the exit along the axis.
  final ProjectionDirection direction = ProjectionDirection.forward,

  /// The speed in [direction] that exits wherever the release lands; none
  /// when null.
  final double? flickVelocity,
}) {
  /// Creates an exit past [threshold] in [direction] (defaults to
  /// [ProjectionDirection.forward]).
  this;

  int get _sign => direction == ProjectionDirection.forward ? 1 : -1;

  /// Whether a release that lands at [landing], moving at [velocity],
  /// takes this exit.
  bool passes(double landing, double velocity) {
    final sign = _sign;
    if (sign * (landing - threshold) > 0) return true;
    final flick = flickVelocity;
    return flick != null && sign * velocity > flick;
  }

  @override
  bool operator ==(Object other) =>
      other is ProjectionExit &&
      other.threshold == threshold &&
      other.direction == direction &&
      other.flickVelocity == flickVelocity;

  @override
  int get hashCode => Object.hash(threshold, direction, flickVelocity);

  @override
  String toString() =>
      'ProjectionExit(threshold: $threshold, direction: $direction, '
      'flickVelocity: $flickVelocity)';
}
