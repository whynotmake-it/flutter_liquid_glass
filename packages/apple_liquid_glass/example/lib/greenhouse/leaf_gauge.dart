import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The outline of a leaf that fills [size], its tip up and to the right.
Path leafPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.90, h * 0.02)
    ..cubicTo(w * 1.04, h * 0.30, w * 1.02, h * 0.72, w * 0.66, h * 0.90)
    ..cubicTo(w * 0.50, h * 0.98, w * 0.32, h * 0.97, w * 0.20, h * 0.88)
    ..cubicTo(w * 0.14, h * 0.92, w * 0.10, h * 0.96, w * 0.07, h * 0.99)
    ..cubicTo(w * 0.04, h * 1.00, w * 0.01, h * 0.98, w * 0.02, h * 0.95)
    ..cubicTo(w * 0.04, h * 0.91, w * 0.08, h * 0.86, w * 0.12, h * 0.81)
    ..cubicTo(w * -0.08, h * 0.60, w * 0.00, h * 0.34, w * 0.26, h * 0.20)
    ..cubicTo(w * 0.46, h * 0.09, w * 0.74, h * 0.12, w * 0.90, h * 0.02)
    ..close();
}

/// A gauge of glass in a leaf's outline, with water standing in it as high as
/// [level].
///
/// The glass is a `GlassSurface` with the leaf for its `outline`: liquid
/// glass bends and lights it as it does a capsule. The water and the veins are
/// painted inside, cut to the outline by the surface.
class const LeafGauge({
  /// How full the leaf is, 0 to 1.
  required final MotionValue<double> level,
  required final Size size,
  required final Widget child,
  final Glass glass = const Glass.clear(),
  super.key,
}) extends StatelessWidget {
  static const water = Color(0xFF1E9BF0);

  @override
  Widget build(BuildContext context) => GlassSurface(
    outline: const GlassPathBorder(leafPath),
    glass: glass,
    child: SizedBox.fromSize(
      size: size,
      child: CustomPaint(
        painter: _LeafPainter(level),
        child: Center(child: child),
      ),
    ),
  );
}

class _LeafPainter(final MotionValue<double> level) extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    _paintWater(canvas, size);
    _paintVeins(canvas, size);
  }

  void _paintWater(Canvas canvas, Size size) {
    final full = level.value;
    if (full <= 0.001) return;
    final top = size.height * (1 - full * 0.92);
    final swell = math.min(3 + level.velocity.abs() * 16, 12);
    for (final (shift, alpha) in const [(1.9, 0.35), (0.0, 0.6)]) {
      final edge = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 4; x += 4) {
        edge.lineTo(
          x,
          top + swell * math.sin(x / 34 + full * 18 + shift) * (1 - shift / 4),
        );
      }
      edge
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        edge,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  LeafGauge.water.withValues(alpha: alpha),
                  const Color(0xFF0B5FC4).withValues(alpha: alpha + 0.2),
                ],
              ).createShader(
                Rect.fromLTRB(0, top, size.width, size.height),
              ),
      );
    }
  }

  void _paintVeins(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x40FFFFFF);
    final rib = Path()
      ..moveTo(w * 0.16, h * 0.84)
      ..cubicTo(w * 0.34, h * 0.62, w * 0.58, h * 0.36, w * 0.84, h * 0.11);
    canvas.drawPath(rib, paint);
    final along = rib.computeMetrics().first;
    for (final at in const [0.22, 0.40, 0.58, 0.75]) {
      final tangent = along.getTangentForOffset(along.length * at)!;
      final reach = w * 0.34 * (1 - (at - 0.42).abs());
      for (final side in const [-0.75, 0.75]) {
        final way = Offset.fromDirection(-tangent.angle + side);
        final end = tangent.position + way * reach;
        final bend =
            tangent.position +
            way * (reach * 0.5) +
            tangent.vector * (reach * 0.16);
        canvas.drawPath(
          Path()
            ..moveTo(tangent.position.dx, tangent.position.dy)
            ..quadraticBezierTo(bend.dx, bend.dy, end.dx, end.dy),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => level != oldDelegate.level;
}
