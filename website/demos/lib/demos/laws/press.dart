import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PulledTile(final GlassPressMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<PulledTile> createState() => _PulledTileState();
}

class _PulledTileState() extends State<PulledTile> {
  late final _interactions = [FollowInteraction(widget.motion)];
  late final _glass = widget.motion.select(
    (press) => press.pressing(
      const GlassFrame(shape: LiquidRoundedSuperellipse(radius: 34)),
    ),
  );
  late final _content = widget.motion.selectContent();

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: InputRegion(
      interactions: _interactions,
      child: GlassSurface.live(
        frame: _glass,
        child: SizedBox.square(
          dimension: 116,
          child: MotionTransition(
            offset: _content.offset,
            scaleX: _content.scaleX,
            scaleY: _content.scaleY,
            child: const Center(child: Text('Pull me')),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

class const PressDemo({super.key}) extends StatefulWidget {
  @override
  State<PressDemo> createState() => _PressDemoState();
}

class _PressDemoState() extends State<PressDemo> {
  final _motion = GlassPressMotion(size: const Size.square(116));

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      seconds: 2.5,
      low: 0.9,
      high: 1.3,
      rules: const [(1, '1'), (1.1, '1.1'), (1.2, '1.2')],
      lines: [
        Line('Width', GlassColors.systemBlue, () => _motion.scaleX),
        Line('Height', GlassColors.systemOrange, () => _motion.scaleY),
      ],
    ),
    child: PulledTile(_motion),
  );
}

const demo = Demo(
  child: PressDemo(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 1.35,
);
