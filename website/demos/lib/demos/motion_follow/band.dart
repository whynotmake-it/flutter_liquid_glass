import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Tether({super.key}) extends StatefulWidget {
  @override
  State<Tether> createState() => _TetherState();
}

class _TetherState() extends State<Tether> {
  final _finger = MotionValue<double>(0);
  final _card = MotionValue<double>(0);

  // #docregion band
  static const _band = RubberBand(-60, 60, dimension: 120);

  late final List<Interaction> _interactions = [
    DragInteraction(
      axis: Axis.horizontal,
      onUpdate: (drag) {
        _finger.target = drag.translation.dx;
        _card.target = _band.apply(drag.translation.dx);
      },
      onEnd: (drag) => _home(),
      onCancel: (t) => _home(),
    ),
  ];
  // #enddocregion band

  void _home() => withSpring(Spring.snappy, () {
    _finger.target = 0;
    _card.target = 0;
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 18,
    children: [
      CustomPaint(
        painter: BandScale(_finger, _card),
        child: const SizedBox(width: 420, height: 64),
      ),
      InputRegion(
        interactions: _interactions,
        child: MotionTransition(
          translateX: _card,
          child: const GlassSurface(
            glass: Glass.clear(),
            child: SizedBox(width: 120, height: 72),
          ),
        ),
      ),
    ],
  );
}
// #enddocregion

class BandScale(
  final MotionValue<double> finger,
  final MotionValue<double> card,
) extends CustomPainter {
  this : super(repaint: Listenable.merge([finger, card]));

  static const _white = Color(0xFFFFFFFF);
  static const _style = TextStyle(
    fontFamily: 'Inter',
    color: _white,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  @override
  void paint(Canvas canvas, Size size) {
    _bar(canvas, size, 6, 'Finger', finger.value, const Color(0xB3FFFFFF));
    _bar(canvas, size, 38, 'Card', card.value, _white);
    final edge = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = 1.5;
    for (final x in [-60.0, 60.0]) {
      final at = size.width / 2 + x;
      canvas.drawLine(Offset(at, 0), Offset(at, size.height), edge);
    }
  }

  void _bar(
    Canvas canvas,
    Size size,
    double top,
    String name,
    double value,
    Color color,
  ) {
    final middle = size.width / 2;
    final rect = Rect.fromLTRB(
      value < 0 ? middle + value : middle,
      top,
      value < 0 ? middle : middle + value,
      top + 20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(5)),
      Paint()..color = color,
    );
    final text = TextPainter(
      text: TextSpan(text: '$name ${value.abs().round()}', style: _style),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      Offset(value < 0 ? middle + 68 : middle - text.width - 68, top + 1),
    );
  }

  @override
  bool shouldRepaint(BandScale oldDelegate) => false;
}

const demo = Demo(child: Tether(), backdrop: Backdrop.dunes, height: 300);
