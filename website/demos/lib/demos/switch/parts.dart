import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DaySwitch({super.key}) extends StatefulWidget {
  @override
  State<DaySwitch> createState() => _DaySwitchState();
}

class _DaySwitchState() extends State<DaySwitch> {
  var _day = true;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSwitch(
    value: _day,
    onChanged: (day) => setState(() => _day = day),
    semanticLabel: 'Daylight',
    style: GlassSwitchStyle(
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _Sky(details.progress))),
          Positioned.fill(child: GlassSwitchThumb(details: details)),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class _Sky(final MotionSelection<double> day) extends CustomPainter {
  this : super(repaint: day);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final light = day.value.clamp(0.0, 1.0);
    canvas
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(14)))
      ..drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(
                const Color(0xFF0B1240),
                const Color(0xFF3D9BE9),
                light,
              )!,
              Color.lerp(
                const Color(0xFF3A2A78),
                const Color(0xFFFFD9A0),
                light,
              )!,
            ],
          ).createShader(box),
      )
      ..drawCircle(
        Offset(size.width * 0.3, size.height * (1.2 - 0.75 * light)),
        5,
        Paint()..color = const Color(0xFFFFF1B8),
      );
    final star = Paint()..color = Color.fromRGBO(255, 255, 255, 1 - light);
    for (final at in const [Offset(44, 7), Offset(52, 15), Offset(38, 19)]) {
      canvas.drawCircle(at, 0.9, star);
    }
  }

  @override
  bool shouldRepaint(_Sky old) => old.day != day;
}
// #enddocregion

const demo = Demo(child: DaySwitch(), height: 300, zoom: 3);
