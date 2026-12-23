import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const EggTimer({super.key}) extends StatelessWidget {
  // #docregion look
  void _ring(BuildContext context) => showGlassAlert(
    context: context,
    title: const Text('Eggs are done'),
    message: const Text('Six minutes, soft in the middle.'),
    style: GlassAlertStyle(
      builder: (context, details) => EggAlert(details: details),
    ),
    actions: const [
      GlassAlertAction(child: Text('One more')),
      GlassAlertAction(isDefaultAction: true, child: Text('Stop')),
    ],
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => _ring(context),
    child: const Text('Egg timer'),
  );
}

class const EggAlert({required final GlassAlertDetails details, super.key})
    extends StatefulWidget {
  @override
  State<EggAlert> createState() => _EggAlertState();
}

class _EggAlertState() extends State<EggAlert> {
  late final _frame = MotionSelection(
    () => GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 44),
      opacity: widget.details.opacity.value,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final GlassAlertDetails(:title, :message, :actions, :onChosen) =
        widget.details;
    return SizedBox(
      width: 300,
      child: GlassSurface.live(
        role: GlassRole.panel,
        frame: _frame,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CustomPaint(size: Size(72, 84), painter: _Egg()),
              const SizedBox(height: 12),
              GlassDefaultTextStyle(
                role: GlassTextRole.title2,
                style: const TextStyle(fontWeight: FontWeight.w800),
                child: title!,
              ),
              GlassDefaultTextStyle(
                role: GlassTextRole.subheadline,
                child: message!,
              ),
              const SizedBox(height: 16),
              GlassAlertActions(
                actions: actions,
                onChosen: onChosen,
                style: const GlassAlertStyle(
                  defaultActionFillColor: Color(0xFFE39A10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Egg() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shell = Path()
      ..moveTo(box.center.dx, 0)
      ..cubicTo(size.width * 0.86, 0, size.width, 46, size.width, 52)
      ..arcTo(
        Rect.fromLTRB(0, 20, size.width, size.height),
        0,
        math.pi,
        false,
      )
      ..cubicTo(0, 46, size.width * 0.14, 0, box.center.dx, 0)
      ..close();
    canvas
      ..drawPath(shell, Paint()..color = const Color(0xFFFFF8E8))
      ..drawCircle(
        box.center + const Offset(0, 10),
        20,
        Paint()..color = const Color(0xFFF7B52C),
      );
  }

  @override
  bool shouldRepaint(_Egg oldDelegate) => false;
}
// #enddocregion

const demo = Demo(
  child: EggTimer(),
  backdrop: Backdrop.bloom,
  height: 480,
  zoom: 1.4,
);
