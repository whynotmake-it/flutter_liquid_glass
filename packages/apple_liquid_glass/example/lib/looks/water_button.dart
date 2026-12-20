import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A glass button's body as a tank: water stands in it as high as [level],
/// ripples while it rises, and the button's stock label floats over it.
///
/// A `GlassButtonStyle.builder` hands it the button's [details], so the lift,
/// the lean and the glow stay iOS's.
class const WaterBody({
  required final GlassButtonDetails details,

  /// How full the tank is, 0 to 1.
  required final MotionValue<double> level,
  final GlassControlSize controlSize = GlassControlSize.medium,
  final bool loading = false,
  super.key,
}) extends StatelessWidget {
  static const water = Color(0xFF1E9BF0);

  @override
  Widget build(BuildContext context) => GlassSurface.live(
    frame: details.body,
    states: details.statesListenable,
    child: CustomPaint(
      painter: _WaterPainter(level),
      child: GlassButtonLabel(
        controlSize: controlSize,
        loading: loading,
        foregroundColor: GlassDynamicColor.resolve(GlassColors.label, context),
        child: details.label,
      ),
    ),
  );
}

class _WaterPainter(final MotionValue<double> level) extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    final full = level.value;
    if (full <= 0.001) return;
    final top = size.height * (1 - full);
    final ripple = math.min(level.velocity.abs() * 5, size.height * 0.12);
    final edge = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 4; x += 4) {
      edge.lineTo(x, top + ripple * math.sin(x / 13 + full * 22));
    }
    edge
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      edge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            WaterBody.water.withValues(alpha: 0.45),
            WaterBody.water.withValues(alpha: 0.85),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) => level != oldDelegate.level;
}
