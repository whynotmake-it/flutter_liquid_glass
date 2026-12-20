import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:meta/meta.dart';

export 'package:liquid_glass_renderer/painting.dart' show LiquidGlassField;

/// The outline of a glass body that no [LiquidShape] describes, such as a
/// popover and its arrow as one shape.
///
/// [path] is the body's edge in the coordinates of the box its surface
/// was laid out in: the flat renderer fills it and clips the content to
/// it. [field] is the body's signed distance field in the same
/// coordinates, from which the liquid renderer shades the body as one
/// glass, edge light and refraction included, when the surface has a
/// layer of its own; without a field and in a shared group the liquid
/// renderer draws the body flat.
///
/// The field is computed the first time a renderer reads it, so a
/// renderer that only fills the body never pays for it.
///
/// See also:
///
///  * [LiquidShape], the shapes a body usually draws.
///  * `GlassFrame.outline`, which draws a body by an outline.
///  * [LiquidGlassField], the distance field the liquid renderer shades from.
final class GlassOutline(
  /// The edge of the body.
  final Path path, {
  LiquidGlassField? Function()? field,
}) {
  /// Creates the outline whose edge is [path] and whose field, if any,
  /// [field] computes when first read.
  this : _fieldOf = field;

  final LiquidGlassField? Function()? _fieldOf;

  /// The body's signed distance field, or null.
  late final LiquidGlassField? field = _fieldOf?.call();

  /// The box the body occupies.
  Rect get bounds => path.getBounds();
}

/// A border whose edge is any path of its box's size: a hand-drawn outline
/// where Flutter takes a [ShapeBorder], such as `GlassSurface.outline`.
///
/// ```dart
/// Path kite(Size size) => Path()
///   ..moveTo(size.width / 2, 0)
///   ..lineTo(size.width, size.height * 0.4)
///   ..lineTo(size.width / 2, size.height)
///   ..lineTo(0, size.height * 0.4)
///   ..close();
///
/// const border = GlassPathBorder(kite);
/// ```
///
/// Two are equal when their [pathOf] is: a top-level or static function
/// equals itself. One made of a closure inside `build` equals no other, so
/// what measures the border measures it again in each build; keep that one
/// in a field.
///
/// It paints nothing of its own, and its path follows its box, so [scale]
/// leaves it as it is.
///
/// See also:
///
///  * [GlassOutline], an outline in one box of its own, for a body that moves.
@immutable
final class const GlassPathBorder(
  /// The closed edge in a box of the given size, its top left at the origin.
  final Path Function(Size size) pathOf,
) extends ShapeBorder {
  /// Creates the border whose edge [pathOf] draws.
  this;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final path = pathOf(rect.size);
    return rect.topLeft == Offset.zero ? path : path.shift(rect.topLeft);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) =>
      other is GlassPathBorder && other.pathOf == pathOf;

  @override
  int get hashCode => pathOf.hashCode;

  @override
  String toString() => 'GlassPathBorder($pathOf)';
}

/// Package-internal members of [GlassOutline].
@internal
extension GlassOutlineInternal on GlassOutline {
  /// Whether the body has a [field] to shade it from.
  bool get hasField => _fieldOf != null;
}
