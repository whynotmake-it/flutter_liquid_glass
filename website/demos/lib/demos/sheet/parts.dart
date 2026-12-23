import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WaterTankPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        showDragHandle: true,
        semanticLabel: 'Water tank',
        style: _tank,
        builder: (context) => const WaterTank(),
      ),
      child: const Text('Water tank'),
    ),
  );
}

// #docregion look
final _tank = GlassSheetStyle(
  backgroundBuilder: (context, details) => Stack(
    fit: StackFit.expand,
    children: [
      GlassSheetBackground(details: details),
      CustomPaint(painter: _Waves(details)),
    ],
  ),
  dragHandleBuilder: (context, details) => AnimatedRotation(
    turns: details.detents.indexOf(details.detent) / 2,
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOutBack,
    child: Icon(
      CupertinoIcons.chevron_up,
      size: 20,
      color: GlassColors.systemBlue.resolveFrom(context),
    ),
  ),
);

class _Waves(final GlassSheetBackgroundDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.frame, details.fill]));

  @override
  void paint(Canvas canvas, Size size) {
    final height = details.frame.value.rect?.height ?? size.height;
    for (final (depth, shift) in const [(120.0, 0.0), (92.0, 2.1)]) {
      final water = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 8; x += 8) {
        final wave = math.sin(x / 46 + height / 40 + shift) * 9;
        water.lineTo(x, size.height - depth + wave);
      }
      water.lineTo(size.width + 8, size.height);
      canvas.drawPath(water, Paint()..color = const Color(0x382E9BF0));
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => details != oldDelegate.details;
}
// #enddocregion look

class const WaterTank({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(top: 34),
    children: const [
      GlassListSection(
        header: Text('Water tank'),
        children: [
          GlassListRow(title: Text('Level'), detail: Text('64 l')),
          GlassListRow(title: Text('Lasts until'), detail: Text('Friday')),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: WaterTankPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.alpine,
  height: 520,
);
