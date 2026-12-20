import 'package:apple_liquid_glass/src/foundation/frame.dart';
import 'package:apple_liquid_glass/src/foundation/outline.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';

export 'package:liquid_glass_renderer/painting.dart'
    show
        LiquidGlassBody,
        LiquidGlassPathSilhouette,
        LiquidGlassShapeSilhouette,
        LiquidGlassSilhouette,
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape;

/// Where a frame draws its body in the box its surface was laid out in, as
/// live glass draws it ([LiquidGlassBody]), and the shape it draws there.
///
/// What is drawn on the body (its fill, rim, ring, clip and glow) is drawn
/// in the body's own coordinates under [toBox] ([paintIn]). The content is
/// centered on the body, or stays where it was laid out under an [outline].
///
/// See also:
///
///  * [GlassFrame], whose body [GlassBody.of] gives in a box.
///  * [GlassOutline], the edge of a body that no shape describes.
///  * [LiquidGlassBody], the renderer's body it extends.
@immutable
final class const GlassBody._(
  super.box, {
  required super.rect,
  required super.scaleX,
  required super.scaleY,

  /// The body's shape.
  required final LiquidShape shape,

  /// The body's own edge, in the box's coordinates, or null to draw
  /// [shape].
  required final GlassOutline? outline,
}) extends LiquidGlassBody {
  /// The body [frame] draws in a box of [box].
  factory GlassBody.of(GlassFrame frame, Size box) => GlassBody._(
    box,
    rect: frame.bodyRect,
    scaleX: frame.scaleX,
    scaleY: frame.scaleY,
    shape: frame.shape,
    outline: frame.outline,
  );

  /// The radius of the body's corners in its own coordinates, its top
  /// corners' where the bottom ones differ ([glassCornerRadii]).
  double get radius => glassCornerRadii(shape, bounds.size).top;

  /// The radius of the body's corners as seen in the box: [radius] scaled
  /// with the body, by the lesser of its scales where they differ.
  double get drawnRadius => radius * (scaleX < scaleY ? scaleX : scaleY).abs();

  /// The body's edge in its own coordinates.
  Path get edge => switch (outline) {
    final outline? => outline.path.shift(-rect.topLeft),
    null => shape.getOuterPath(bounds),
  };

  // An outline is drawn in the box's coordinates, and so is what it cuts.
  @override
  Offset get childOffset => outline == null ? super.childOffset : -rect.topLeft;

  @override
  Matrix4? get childToBox => outline == null ? super.childToBox : null;

  /// What the body fills and casts its shadows by, in its own coordinates.
  LiquidGlassSilhouette get silhouette => outline == null
      ? LiquidGlassSilhouette.shape(shape, bounds)
      : LiquidGlassSilhouette.path(edge);

  /// The body's edge as drawn in the box.
  Path get edgeInBox {
    if (outline case final outline?) return outline.path;
    final toBox = this.toBox;
    return toBox == null ? edge : edge.transform(toBox.storage);
  }

  /// Runs [paint] with [canvas] in the body's coordinates, the box's top
  /// left at [offset].
  void paintIn(Canvas canvas, Offset offset, void Function(Canvas) paint) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    if (toBox case final toBox?) canvas.transform(toBox.storage);
    paint(canvas);
    canvas.restore();
  }

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is GlassBody &&
      other.shape == shape &&
      other.outline == outline;

  @override
  int get hashCode => Object.hash(super.hashCode, shape, outline);

  @override
  String toString() =>
      'GlassBody($rect in $boxSize'
      '${scaleX == 1 && scaleY == 1 ? '' : ', scale: $scaleX x $scaleY'}, '
      '$shape'
      '${outline == null ? '' : ', outline: ${describeIdentity(outline)}'})';
}

/// The radii [shape]'s top and bottom corners draw at in a box of [size]:
/// radii that overflow a side scaled down together, as Flutter scales them
/// (`scaleRadii`), and an oval's half its short side; none in an empty box.
///
/// See also:
///
///  * [GlassBody.radius], the corner radius of a body in its own coordinates.
///  * [GlassBody.drawnRadius], the same radius as seen in the box.
GlassCornerRadii glassCornerRadii(LiquidShape shape, Size size) {
  if (size.isEmpty) return const GlassCornerRadii(top: 0, bottom: 0);
  final box = Offset.zero & size;
  final drawn = switch (shape) {
    LiquidRoundedSuperellipse(:final borderRadius) =>
      borderRadius.toRSuperellipse(box).scaleRadii(),
    LiquidRoundedRectangle(:final radius) => RSuperellipse.fromRectAndRadius(
      box,
      Radius.circular(radius),
    ).scaleRadii(),
    LiquidOval() => null,
  };
  if (drawn == null) {
    final half = size.shortestSide / 2;
    return GlassCornerRadii(top: half, bottom: half);
  }
  return GlassCornerRadii(top: drawn.tlRadiusX, bottom: drawn.blRadiusX);
}

/// The radii a shape's top and bottom corners draw at in a box.
///
/// See also:
///
///  * [glassCornerRadii], which answers them.
@immutable
final class const GlassCornerRadii({
  /// The radius of the top corners, in points.
  required final double top,

  /// The radius of the bottom corners, in points.
  required final double bottom,
}) {
  /// Creates the radii.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassCornerRadii && other.top == top && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(top, bottom);

  @override
  String toString() => 'GlassCornerRadii($top, $bottom)';
}
