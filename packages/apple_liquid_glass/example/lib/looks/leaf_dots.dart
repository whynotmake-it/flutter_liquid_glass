import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The dots of a page control as buds, the current page's open into a leaf.
///
/// Drawn from the pose `RawGlassPageControl` hands its builder: where each
/// indicator stands and how far it is filled.
class const LeafDots({
  required final GlassPageControlDetails details,
  required final Color color,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _LeafPainter(details, color));
}

class _LeafPainter(final GlassPageControlDetails details, final Color color)
    extends CustomPainter {
  this : super(repaint: details.pose);

  static final _leaf = Path()
    ..moveTo(0, 1)
    ..cubicTo(-1.1, 0.3, -0.7, -0.6, 0, -1.2)
    ..cubicTo(0.7, -0.6, 1.1, 0.3, 0, 1)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final pose = details.pose.value;
    for (final (index, box) in pose.indicators.indexed) {
      final open = index == pose.page ? 1.0 : pose.fills[index];
      final paint = Paint()
        ..color = Color.lerp(const Color(0x80FFFFFF), color, open)!;
      final bud = box.shortestSide * 0.42;
      canvas
        ..save()
        ..translate(box.center.dx, box.center.dy)
        ..rotate(math.pi / 5 * open)
        ..scale(bud * (1 + open * 1.1))
        ..drawPath(_leaf, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) =>
      details.pose != oldDelegate.details.pose || color != oldDelegate.color;
}
