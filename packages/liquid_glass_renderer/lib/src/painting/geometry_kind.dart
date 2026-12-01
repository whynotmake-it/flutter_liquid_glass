import 'package:meta/meta.dart';

/// What a glass is, as far as where the final shader takes its geometry from
/// goes: how many shapes it draws, and whether they fuse into a field or
/// carry looks of their own.
@immutable
@internal
final class ShapeCensus {
  /// Creates the census of glass of [shapes] shapes.
  const ShapeCensus({
    required this.shapes,
    this.field = false,
    this.looks = false,
    this.leans = false,
  });

  /// Glass with no geometry yet.
  static const ShapeCensus none = ShapeCensus(shapes: 0);

  /// One plain shape.
  static const ShapeCensus one = ShapeCensus(shapes: 1);

  /// How many shapes it draws.
  final int shapes;

  /// Whether its shapes fuse into a field.
  final bool field;

  /// Whether its shapes carry looks of their own.
  final bool looks;

  /// Whether its shapes turn their normals toward their centers, as large
  /// iOS 27 regular glass does.
  final bool leans;

  @override
  bool operator ==(Object other) =>
      other is ShapeCensus &&
      other.shapes == shapes &&
      other.field == field &&
      other.looks == looks &&
      other.leans == leans;

  @override
  int get hashCode => Object.hash(shapes, field, looks, leans);
}

/// Where the final shader takes the geometry of a draw from.
///
/// Decided by what glass a draw holds, never by whether it moves, in
/// [geometryKindOf] alone.
@internal
sealed class GeometryKind {
  const GeometryKind();
}

/// One shape of one look, which the final shader works out at each fragment.
@internal
final class ComputedShape extends GeometryKind {
  /// Creates the kind.
  const ComputedShape();
}

/// The atlas of one glass: several shapes, a fused field, shapes with looks
/// of their own, or a shape whose normals lean to its center.
@internal
final class OwnAtlas extends GeometryKind {
  /// Creates the kind.
  const OwnAtlas();
}

/// One atlas of all the glass one filter draws.
@internal
final class SharedAtlas extends GeometryKind {
  /// Creates the kind.
  const SharedAtlas();
}

/// Where the geometry of one filter drawing [glass] comes from.
///
/// Glass encodes its own geometry as `geometryKindOf([census])` when it paints,
/// before the frame is planned; `compilePlan` gives every read the kind of the
/// glass it draws, so a read of one glass draws the geometry that glass
/// encoded.
@internal
GeometryKind geometryKindOf(List<ShapeCensus> glass) => switch (glass) {
  // The shader that works one shape out has no work register left on a
  // Mali-G78 for a lean; an atlas costs a pass where the glass changes shape
  // and no more to draw.
  [ShapeCensus(shapes: 1, field: false, looks: false, leans: false)] =>
    const ComputedShape(),
  [] || [_] => const OwnAtlas(),
  _ => const SharedAtlas(),
};
