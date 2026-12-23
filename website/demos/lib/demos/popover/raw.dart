import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ParrotButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Builder(
    builder: (parrot) => GlassButton(
      semanticLabel: 'Ask the parrot',
      onPressed: () => showPresentation(
        parrot,
        _speechRoute(GlassAnchor.context(parrot)),
      ),
      child: const Icon(CupertinoIcons.chat_bubble),
    ),
  );
}

// #docregion look
PresentationRoute<void> _speechRoute(GlassAnchor anchor) => PresentationRoute(
  presentation: Presentation<void, PopoverMotion>(
    motion: (environment) => PopoverMotion(clock: environment.clock),
    builder: (context, motion) => RawGlassPopover(
      anchor: anchor,
      motion: motion,
      glassBuilder: (context, details) => MotionTransition(
        opacity: details.opacity,
        child: CustomPaint(painter: _Speech(details.shape)),
      ),
      child: MotionTransition(
        opacity: motion.select((motion) => motion.opacity),
        child: const Speech('Pieces of eight, please.'),
      ),
    ),
  ),
);

class const _Speech(final PopoverShape shape) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas
    ..drawPath(shape.path, Paint()..color = const Color(0xFFFFE066))
    ..drawPath(
      shape.path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF20201C),
    );

  @override
  bool shouldRepaint(_Speech oldDelegate) => shape != oldDelegate.shape;
}
// #enddocregion look

class const Speech(final String words, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(
      words,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: Color(0xFF20201C),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.9), child: ParrotButton()),
  backdrop: Backdrop.coast,
  height: 400,
  zoom: 1.6,
);
