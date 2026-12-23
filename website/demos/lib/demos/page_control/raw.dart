import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const MoonWeek({super.key}) extends StatefulWidget {
  @override
  State<MoonWeek> createState() => _MoonWeekState();
}

class _MoonWeekState() extends State<MoonWeek> {
  var _night = 2;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassPageControl(
    count: 7,
    page: _night,
    onChanged: (night) => setState(() => _night = night),
    semanticLabel: 'Night',
    builder: (context, details) => CustomPaint(painter: _Moons(details.pose)),
  );
  // #enddocregion look
}

class _Moons(final MotionSelection<GlassPageControlPose> pose)
    extends CustomPainter {
  this : super(repaint: pose);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassPageControlPose(:indicators, :page) = pose.value;
    for (final (night, box) in indicators.indexed) {
      final disc = Rect.fromCircle(
        center: box.center,
        radius: box.height * (night == page ? 0.72 : 0.5),
      );
      final lit = night / (indicators.length - 1);
      final half = Path()..addArc(disc, -1.5708, 3.1416);
      final bulge = Path()
        ..addOval(
          Rect.fromCenter(
            center: disc.center,
            width: disc.width * (2 * lit - 1).abs(),
            height: disc.height,
          ),
        );
      canvas
        ..drawOval(disc, Paint()..color = const Color(0x40FFFFFF))
        ..drawPath(
          Path.combine(
            lit < 0.5 ? PathOperation.difference : PathOperation.union,
            half,
            bulge,
          ),
          Paint()
            ..color = night == page
                ? const Color(0xFFFFF1B8)
                : const Color(0xB3FFFFFF),
        );
    }
  }

  @override
  bool shouldRepaint(_Moons old) => old.pose != pose;
}
// #enddocregion

const demo = Demo(
  child: MoonWeek(),
  backdrop: Backdrop.aurora,
  height: 260,
  zoom: 3.4,
);
