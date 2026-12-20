import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Three leaves that swell one after another while a task runs.
///
/// A `GlassActivityIndicatorStyle.builder` hands it the indicator's
/// [details], whose image turns as iOS's spokes do.
class const BreathingLeaves({
  required final GlassActivityIndicatorDetails details,
  required final List<Color> colors,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final height = details.size.extent;
    return SizedBox(
      width: height * 1.7,
      height: height,
      child: details.shown
          ? CustomPaint(painter: _LeavesPainter(details.image, colors))
          : null,
    );
  }
}

class _LeavesPainter(
  final ValueListenable<int> image,
  final List<Color> colors,
) extends CustomPainter {
  this : super(repaint: image);

  static final _leaf = Path()
    ..moveTo(0, 1)
    ..cubicTo(-1, 0.4, -0.8, -0.5, 0, -1)
    ..cubicTo(0.8, -0.5, 1, 0.4, 0, 1)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / colors.length;
    final turn = image.value / ActivityMotion.images;
    for (final (index, color) in colors.indexed) {
      final phase = turn - index / colors.length;
      final breath = 0.5 + 0.5 * math.cos(phase * 2 * math.pi);
      canvas
        ..save()
        ..translate(step * (index + 0.5), size.height / 2)
        ..rotate((index - (colors.length - 1) / 2) * 0.42)
        ..scale(size.height * (0.27 + 0.2 * breath))
        ..drawPath(
          _leaf,
          Paint()..color = color.withValues(alpha: 0.4 + 0.6 * breath),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeavesPainter oldDelegate) =>
      image != oldDelegate.image || colors != oldDelegate.colors;
}
