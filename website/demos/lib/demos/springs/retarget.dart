import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/springs/_chart.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Retarget({super.key}) extends StatefulWidget {
  @override
  State<Retarget> createState() => _RetargetState();
}

class _RetargetState() extends State<Retarget> {
  static const _seconds = 1.2;

  static const _animations = {
    'Spring': (Spring.smooth, GlassColors.systemBlue),
    'Curve': (TimingCurve(duration: 0.5), GlassColors.systemOrange),
    'Additive curve': (
      TimingCurve(duration: 0.5, additive: true),
      GlassColors.systemGreen,
    ),
  };

  var _turn = 0.22;

  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    final ink = resolved(GlassColors.label);
    return Column(
      children: [
        Wrap(
          spacing: 18,
          children: [
            for (final MapEntry(key: name, value: (_, color))
                in _animations.entries)
              Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: resolved(color),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) => setState(() {
                final at = details.localPosition.dx / constraints.maxWidth;
                _turn = (at * _seconds).clamp(0.05, 0.6);
              }),
              child: CustomPaint(
                size: Size.infinite,
                painter: _Courses(
                  [
                    for (final (animation, color) in _animations.values)
                      (animation, resolved(color)),
                  ],
                  turn: _turn,
                  ink: ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Courses(
  final List<(MotionAnimation, Color)> animations, {
  required final double turn,
  required final Color ink,
}) extends CustomPainter {
  final _lines = [
    for (final (animation, color) in animations)
      (
        color: color,
        rise: _rise(animation),
        turned: _rise(animation)..animate(turn, 0, animation: animation),
      ),
  ];

  static MotionValue<double> _rise(MotionAnimation animation) =>
      MotionValue<double>(0)..animate(0, 1, animation: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final chart = Chart(size: size, seconds: _RetargetState._seconds, ink: ink);
    canvas.drawLine(
      chart.at(turn, -0.05),
      chart.at(turn, 1.1),
      Paint()
        ..color = ink.withValues(alpha: 0.5)
        ..strokeWidth = 1.5,
    );
    chart.paintGround(canvas);
    for (final (:color, :rise, :turned) in _lines.reversed) {
      chart
        ..paintLine(canvas, rise.valueAt, color: color, until: turn)
        ..paintLine(canvas, turned.valueAt, color: color, from: turn);
    }
  }

  @override
  bool shouldRepaint(_Courses oldDelegate) =>
      turn != oldDelegate.turn || ink != oldDelegate.ink;
}
// #enddocregion

const demo = Demo(
  child: Retarget(),
  height: 400,
  zoom: 1.35,
  padding: EdgeInsets.fromLTRB(28, 18, 28, 14),
);
