import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Petals(final ActivityMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<Petals> createState() => _PetalsState();
}

class _PetalsState() extends State<Petals> {
  late final _image = widget.motion.select((motion) => motion.image);

  @override
  void initState() {
    super.initState();
    widget.motion.start(MotionClock.instance.now);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: CustomPaint(
      size: const Size.square(120),
      painter: PetalPainter(_image),
    ),
  );
}

class PetalPainter(final MotionSelection<int> image) extends CustomPainter {
  this : super(repaint: image);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    for (var spoke = 0; spoke < ActivityMotion.spokes; spoke++) {
      final light = ActivityMotion.brightness(spoke, image.value);
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: const Offset(0, -38),
            width: 26,
            height: 40,
          ),
          Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: light),
        )
        ..rotate(2 * math.pi / ActivityMotion.spokes);
    }
  }

  @override
  bool shouldRepaint(PetalPainter old) => old.image != image;
}
// #enddocregion

class const ActivityDemo({super.key}) extends StatefulWidget {
  @override
  State<ActivityDemo> createState() => _ActivityDemoState();
}

class _ActivityDemoState() extends State<ActivityDemo> {
  final _motion = ActivityMotion();
  late final _image = _motion.select((motion) => motion.image);

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.aurora,
    plot: CustomPaint(
      size: Size.infinite,
      painter: _Turn(
        _image,
        ink: GlassColors.label.resolveFrom(context),
        tint: GlassColors.systemPink.resolveFrom(context),
      ),
    ),
    child: GlassSurface(
      glass: const Glass.clear(),
      shape: const LiquidOval(),
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Petals(_motion),
      ),
    ),
  );
}

class _Turn(
  final MotionSelection<int> image, {
  required final Color ink,
  required final Color tint,
}) extends CustomPainter {
  this : super(repaint: image);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 58.0;
    const foot = 20.0;
    final width = (size.width - left) / ActivityMotion.images;
    final height = (size.height - foot) / ActivityMotion.spokes;
    for (var spoke = 0; spoke < ActivityMotion.spokes; spoke++) {
      if (spoke.isEven) {
        _label(
          canvas,
          'Petal ${spoke + 1}',
          (label) => Offset(0, (spoke + 0.5) * height - label.height / 2),
        );
      }
      for (var image = 0; image < ActivityMotion.images; image++) {
        final light = ActivityMotion.brightness(spoke, image);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              left + image * width,
              spoke * height,
              width,
              height,
            ).deflate(1.5),
            const Radius.circular(3),
          ),
          Paint()
            ..color = (image == this.image.value ? tint : ink).withValues(
              alpha: light,
            ),
        );
      }
    }
    for (final (at, text) in const [(0.0, '0 s'), (0.5, '0.4 s')]) {
      _label(
        canvas,
        text,
        (label) => Offset(
          left + 2 + at * (size.width - left),
          size.height - label.height,
        ),
      );
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset Function(TextPainter label) at,
  ) {
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          color: ink.withValues(alpha: 0.62),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label
      ..paint(canvas, at(label))
      ..dispose();
  }

  @override
  bool shouldRepaint(_Turn old) => old.ink != ink || old.image != image;
}

const demo = Demo(
  child: ActivityDemo(),
  frame: DemoFrame.bare,
  height: 330,
  zoom: 1.3,
);
