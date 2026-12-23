import 'package:flutter/rendering.dart';
import 'package:meta/meta.dart';

/// A stroked chevron filling its box, with round ends and joins.
///
/// The default one is drawn as iOS draws the back chevron of a bar and the
/// edit menu's page chevrons: a stroke of 0.19 of the width, its arms 0.12 of
/// the width in from the sides. [GlassChevronPainter.stroke] gives the stroke
/// in points and reaches the box's edges, as the date picker's chevrons are
/// measured.
///
/// NEAR, ours: UIKit draws the chevron as a glyph, whose code names no stroke.
@internal
class const GlassChevronPainter._({
  /// The stroke's color.
  required final Color color,

  /// Whether the tip points to the left side.
  required final bool pointsLeft,
  final double? _stroke,
}) extends CustomPainter {
  /// Paints a chevron in [color] whose tip points left, or right.
  const GlassChevronPainter({required Color color, required bool pointsLeft})
    : this._(color: color, pointsLeft: pointsLeft);

  /// Paints a chevron in [color] whose tip points left, or right, with a
  /// [stroke] points wide, inset from each edge of its box by half of it.
  const GlassChevronPainter.stroke({
    required Color color,
    required bool pointsLeft,
    required double stroke,
  }) : this._(color: color, pointsLeft: pointsLeft, stroke: stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = _stroke ?? size.width * 0.19;
    final arms = _stroke == null ? size.width * 0.12 : 0.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final near = stroke / 2 + arms;
    final far = size.width - near;
    final (tip, ends) = pointsLeft ? (near, far) : (far, near);
    canvas.drawPath(
      Path()
        ..moveTo(ends, stroke / 2)
        ..lineTo(tip, size.height / 2)
        ..lineTo(ends, size.height - stroke / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(GlassChevronPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.pointsLeft != pointsLeft ||
      oldDelegate._stroke != _stroke;
}
