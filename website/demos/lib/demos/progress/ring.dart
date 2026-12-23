import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WaterToday({super.key}) extends StatefulWidget {
  @override
  State<WaterToday> createState() => _WaterTodayState();
}

class _WaterTodayState() extends State<WaterToday> {
  static const _goal = 8.0;

  var _glasses = 3.0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      Stack(
        alignment: Alignment.center,
        children: [
          // #docregion look
          GlassProgressView(
            value: _glasses,
            total: _goal,
            semanticLabel: 'Water today',
            style: GlassProgressViewStyle(
              builder: (context, details) => CustomPaint(
                size: const Size.square(112),
                painter: _Ring(details),
              ),
            ),
          ),
          // #enddocregion look
          Text(
            '${_glasses.round()} of 8',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      GlassStepper(
        value: _glasses,
        max: _goal,
        onChanged: (glasses) => setState(() => _glasses = glasses),
        semanticLabel: 'Glasses of water',
      ),
    ],
  );
}

// #docregion ring
class _Ring(final GlassProgressViewDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.fraction, details.opacity]));

  static const _width = 14.0;
  static const _water = Color(0xFF1E9BF0);

  @override
  void paint(Canvas canvas, Size size) {
    final arc = (Offset.zero & size).deflate(_width / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..strokeCap = StrokeCap.round
      ..color = _water.withValues(alpha: 0.2);
    final turn = switch (details.direction) {
      TextDirection.ltr => 2 * math.pi,
      TextDirection.rtl => -2 * math.pi,
    };
    canvas
      ..drawArc(arc, 0, 2 * math.pi, false, stroke)
      ..drawArc(
        arc,
        -math.pi / 2,
        turn * details.fraction.value.clamp(0.0, 1.0),
        false,
        stroke..color = _water.withValues(alpha: details.opacity.value),
      );
  }

  @override
  bool shouldRepaint(_Ring old) => old.details != details;
}
// #enddocregion ring
// #enddocregion

const demo = Demo(child: WaterToday(), height: 300, zoom: 1.8);
