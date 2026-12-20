import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A list row that fills with water while a finger holds it and drains as it
/// leaves.
///
/// A `GlassListStyle.builder` hands it the row's [details]; its text, its
/// accessories and its separator stay the list's own.
class const RainRow({
  required final GlassListRowBodyDetails details,
  required final Color water,
  super.key,
}) extends StatefulWidget {
  @override
  State<RainRow> createState() => _RainRowState();
}

class _RainRowState() extends State<RainRow> {
  final _level = MotionValue<double>(0);

  @override
  void didUpdateWidget(RainRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final held = widget.details.states.contains(WidgetState.pressed);
    if (held == (_level.target == 1)) return;
    withSpring(Spring.smooth, () => _level.target = held ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _WaterPainter(_level, widget.water),
    child: widget.details.content,
  );
}

class _WaterPainter(final MotionValue<double> level, final Color water)
    extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    final filled = level.value.clamp(0.0, 1.0);
    if (filled == 0) return;
    const swell = 5.0;
    final top = size.height - (size.height + 2 * swell) * filled + swell;
    final surface = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 8; x += 8) {
      surface.lineTo(
        x,
        math.max(0, top + math.sin(x / 34 + filled * 9) * swell),
      );
    }
    surface
      ..lineTo(size.width + 8, size.height)
      ..close();
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPath(surface, Paint()..color = water);
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) =>
      level != oldDelegate.level || water != oldDelegate.water;
}
