/// A closed shape, drawn on an [Iterable].
///
/// {@template low.sides}
/// It has [sides] sides.
/// {@endtemplate}
///
/// ```dart
/// final list = [Shape];
/// ```
sealed class Shape {
  const Shape({this.scale = 1});

  /// A square.
  const factory Shape.square({double scale, required int size}) = Square;

  /// How much it is scaled.
  final double scale;

  /// How many sides it has.
  int get sides;
}

/// A square of [size].
///
/// {@macro low.sides}
final class const Square({
  /// The length of a side.
  required final int size,
  super.scale,
}) extends Shape {
  /// Creates a square.
  this;

  @override
  int get sides => 4;
}
