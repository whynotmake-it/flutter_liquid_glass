import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Outlined({super.key}) extends StatefulWidget {
  @override
  State<Outlined> createState() => _OutlinedState();
}

class _OutlinedState() extends State<Outlined> {
  final _frame = ValueNotifier(_at(Offset.zero));

  static LiquidGlassShapeFrame _at(Offset pull) => LiquidGlassShapeFrame(
    shape: LiquidRoundedSuperellipse.capsule,
    scaleX: 1 + pull.dx / 260,
    scaleY: 1 - pull.dx / 520,
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanUpdate: (drag) => _frame.value = _at(
      Offset((_frame.value.scaleX - 1) * 260 + drag.delta.dx, 0),
    ),
    child: CustomPaint(
      foregroundPainter: _Ring(_frame),
      child: LiquidGlassLayer(
        child: LiquidGlass.live(
          frame: _frame,
          child: const SizedBox(width: 260, height: 120),
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }
}

// #docregion look
class _Ring(final ValueNotifier<LiquidGlassShapeFrame> frame)
    extends CustomPainter {
  this : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    final body = frame.value.bodyIn(size);
    final outline = frame.value.shape.getOuterPath(body.bounds.inflate(6));
    final toBox = body.toBox;
    canvas.drawPath(
      toBox == null ? outline : outline.transform(toBox.storage),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF0A84FF),
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) => frame != oldDelegate.frame;
}
// #enddocregion look
// #enddocregion

const demo = Demo(child: Outlined(), backdrop: Backdrop.dunes, height: 280);
