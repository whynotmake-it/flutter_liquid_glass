import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A progress view as a tube of glass that fills with water, whose front
/// swells as it runs.
///
/// A `GlassProgressViewStyle.builder` hands it the view's [details], whose
/// fraction moves as iOS's bar does.
class const WaterTube({
  required final GlassProgressViewDetails details,
  final double height = 26,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: GlassSurface(
      glass: const Glass.clear(),
      child: CustomPaint(painter: _WaterPainter(details)),
    ),
  );
}

class _WaterPainter(final GlassProgressViewDetails details)
    extends CustomPainter {
  this
    : super(
        repaint: Listenable.merge([details.fraction, details.opacity]),
      );

  static const _bubbles = [0.12, 0.31, 0.44, 0.63, 0.78, 0.92];

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = details.opacity.value.clamp(0.0, 1.0);
    final filled = details.fraction.value.clamp(0.0, 1.0) * size.width;
    if (opacity == 0 || filled < 0.5) return;
    if (details.direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final bounds = Offset.zero & size;
    final swell = math.sin(filled / 9) * 2.5;
    final front = math.min(size.height / 2, filled / 2);
    final water = Path()
      ..lineTo(filled - front, 0)
      ..quadraticBezierTo(
        filled + front / 2 + swell,
        size.height / 2,
        filled - front,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..clipRSuperellipse(
        RSuperellipse.fromRectAndRadius(
          bounds,
          Radius.circular(size.height / 2),
        ),
      )
      ..drawPath(
        water,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF5CC8FF).withValues(alpha: opacity),
              const Color(0xFF0A78E0).withValues(alpha: opacity),
            ],
          ).createShader(bounds),
      );
    final bubble = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.5 * opacity);
    for (final (index, at) in _bubbles.indexed) {
      final x = at * size.width;
      if (x > filled - front) break;
      canvas.drawCircle(
        Offset(x, size.height * (index.isEven ? 0.34 : 0.62)),
        index.isEven ? 1.6 : 2.4,
        bubble,
      );
    }
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) =>
      details != oldDelegate.details;
}
