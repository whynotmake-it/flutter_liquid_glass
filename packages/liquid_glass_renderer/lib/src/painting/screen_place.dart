import 'dart:math';
import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// How a site's coordinates lie on the screen: shifted, scaled along the
/// axes, or turned.
@internal
@immutable
sealed class ScreenPlace {
  const ScreenPlace();

  /// The place [toScreen] puts its coordinates in.
  factory ScreenPlace.of(Matrix4 toScreen) {
    final m = toScreen.storage;
    bool near(double value, double to) => (value - to).abs() <= tolerance;
    if (m[0] <= 0 ||
        m[5] <= 0 ||
        !near(m[1], 0) ||
        !near(m[4], 0) ||
        !near(m[3], 0) ||
        !near(m[7], 0) ||
        !near(m[15], 1)) {
      return const Turned();
    }
    if (near(m[0], 1) && near(m[5], 1)) return Shifted(Offset(m[12], m[13]));
    return Scaled(m[0], m[5]);
  }

  /// How far an entry may lie from its value and still count as it.
  static const double tolerance = 1e-6;
}

/// Coordinates moved by [offset] and nothing else.
@internal
final class Shifted extends ScreenPlace {
  /// Coordinates moved by [offset].
  const Shifted(this.offset);

  /// The shift, in logical pixels.
  final Offset offset;

  @override
  bool operator ==(Object other) => other is Shifted && other.offset == offset;

  @override
  int get hashCode => offset.hashCode;
}

/// Coordinates scaled by [x] and [y] along the axes, then moved.
@internal
final class Scaled extends ScreenPlace {
  /// Coordinates scaled by [x] and [y], then moved.
  const Scaled(this.x, this.y);

  /// The scales along the axes, both positive.
  final double x;
  final double y;

  /// How many times one axis may be scaled as much as the other for a blur
  /// to follow both by one scale ([blurScale]).
  static const double mostApart = 1.25;

  /// The one scale a blur follows: the axes' own where they are alike, the
  /// mean between them (geometric) where they lie up to [mostApart] times
  /// apart, as on a sheet a finger stretches, or null past that.
  ///
  /// NEAR: over cells of 22 x 14 points at dpr 3 a frost by 4 points and a
  /// scroll edge lie 1.8 and 0.7 levels off the backdrop read on average
  /// where the axes are 1.1 times apart, and 2.3 both at 1.25, where they
  /// lie 1.5 and 0.6 under a scale of both alike (host).
  double? get blurScale => (x - y).abs() <= ScreenPlace.tolerance
      ? x
      : max(x, y) <= mostApart * min(x, y)
      ? sqrt(x * y)
      : null;

  @override
  bool operator ==(Object other) =>
      other is Scaled && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Coordinates flipped, rotated, skewed or seen in perspective.
@internal
final class Turned extends ScreenPlace {
  /// Turned coordinates.
  const Turned();

  @override
  bool operator ==(Object other) => other is Turned;

  @override
  int get hashCode => (Turned).hashCode;
}
