import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const LensPair({super.key}) extends StatefulWidget {
  @override
  State<LensPair> createState() => _LensPairState();
}

class _LensPairState() extends State<LensPair> {
  static const _side = 150.0;

  final _frame = ValueNotifier(_at(const Offset(20, 75)));

  static LiquidGlassShapeFrame _at(Offset place) => LiquidGlassShapeFrame(
    shape: const LiquidRoundedSuperellipse(radius: 44),
    rect: place & const Size.square(_side),
  );

  void _drag(DragUpdateDetails drag) =>
      _frame.value = _at(_frame.value.rect!.topLeft + drag.delta);

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanUpdate: _drag,
    child: Row(
      children: [
        Expanded(
          child: Paper(
            'Full',
            glass: ClearGlass(_frame),
          ),
        ),
        Expanded(
          child: Paper(
            'Fake',
            glass: LiquidGlassTheme.merge(
              fallback: LiquidGlassFallback.always,
              child: ClearGlass(_frame),
            ),
          ),
        ),
      ],
    ),
  );
}

class const ClearGlass(
  final ValueNotifier<LiquidGlassShapeFrame> frame, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: const LiquidGlassSettings.ios27Clear(),
    child: LiquidGlass.live(frame: frame, child: const SizedBox.expand()),
  );
}
// #enddocregion

class const Paper(
  final String word, {
  super.key,
  required final Widget glass,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRect(
    child: CustomPaint(
      painter: const _Lines(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Text(
              word,
              style: const TextStyle(
                fontSize: 150,
                height: 1,
                fontWeight: FontWeight.w800,
                color: Color(0xFF15503C),
              ),
            ),
          ),
          glass,
        ],
      ),
    ),
  );
}

class const _Lines() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFFBF8EF), BlendMode.src);
    final rule = Paint()
      ..color = const Color(0xFF7FA7D9)
      ..strokeWidth = 2;
    for (var y = 15.0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(
      const Offset(46, 0),
      Offset(46, size.height),
      Paint()
        ..color = const Color(0xFFE4574F)
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Lines oldDelegate) => false;
}

const demo = Demo(
  child: LensPair(),
  height: 300,
  padding: EdgeInsets.zero,
  brightness: Brightness.light,
);
