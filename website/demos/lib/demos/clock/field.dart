import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DotField({super.key}) extends StatefulWidget {
  @override
  State<DotField> createState() => _DotFieldState();
}

class _DotFieldState() extends State<DotField> {
  static const _columns = 25;
  static const _rows = 11;

  // #docregion look
  final _pushes = [
    for (var i = 0; i < _columns * _rows; i++) MotionValue(Offset.zero),
  ];

  void _push(Offset finger, Size size) =>
      withSpring(const Spring(duration: 0.45, bounce: 0.45), () {
        for (final (i, push) in _pushes.indexed) {
          final away = _homeOf(i, size) - finger;
          final near = (1 - away.distance / 130).clamp(0.0, 1.0);
          push.target = away * near * 0.9;
        }
      });

  void _release() => withSpring(const Spring(duration: 0.8, bounce: 0.6), () {
    for (final push in _pushes) {
      push.target = Offset.zero;
    }
  });
  // #enddocregion look

  static Offset _homeOf(int i, Size size) => Offset(
    size.width * (i % _columns + 0.5) / _columns,
    size.height * (i ~/ _columns + 0.5) / _rows,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: (details) => _push(details.localPosition, size),
        onPanUpdate: (details) => _push(details.localPosition, size),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: RepaintBoundary(
          child: CustomPaint(size: size, painter: _Dots(_pushes)),
        ),
      );
    },
  );
}

class _Dots(final List<MotionValue<Offset>> pushes) extends CustomPainter {
  this : super(repaint: Listenable.merge(pushes));

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, push) in pushes.indexed) {
      final home = _DotFieldState._homeOf(i, size);
      final offset = push.value;
      canvas.drawCircle(
        home + offset,
        5 + offset.distance / 9,
        Paint()
          ..color = HSVColor.fromAHSV(
            1,
            150 + 190 * home.dx / size.width,
            0.75,
            0.92,
          ).toColor(),
      );
    }
  }

  @override
  bool shouldRepaint(_Dots oldDelegate) => pushes != oldDelegate.pushes;
}
// #enddocregion

const demo = Demo(
  child: DotField(),
  frame: DemoFrame.bare,
  height: 340,
);
