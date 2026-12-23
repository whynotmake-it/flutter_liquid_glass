import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion law
final class CopiesMotion() extends Motion {
  final _repeat = HoldRepeat();
  int copies = 1;
  var _heldLong = false;

  @override
  bool get holds => _repeat.due != null;

  void press(double t) {
    advance(t);
    _repeat.start(t);
    changed();
  }

  void release(double t) {
    advance(t);
    _heldLong = _repeat.repeated;
    _repeat.reset();
    changed();
  }

  void tap(double t) {
    advance(t);
    if (!_heldLong) copies++;
    _heldLong = false;
    changed();
  }

  @override
  void didAdvance(double t) {
    while (_repeat.advance(t, fires: true)) {
      copies++;
    }
  }
}
// #enddocregion law

class const Copies(final CopiesMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<Copies> createState() => _CopiesState();
}

class _CopiesState() extends State<Copies> {
  late final _count = widget.motion.select((motion) => motion.copies);
  late final _interactions = [
    PressInteraction(
      onHighlightChanged: (t, {required highlighted}) =>
          highlighted ? widget.motion.press(t) : widget.motion.release(t),
      onTap: widget.motion.tap,
    ),
  ];

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        ValueListenableBuilder(
          valueListenable: _count,
          builder: (context, count, _) => Text(
            '$count',
            style: const TextStyle(
              fontSize: 54,
              fontWeight: FontWeight.w700,
              color: Color(0xFFFFFFFF),
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        InputRegion(
          interactions: _interactions,
          semantics: const SemanticsProperties(
            label: 'One more copy',
            button: true,
          ),
          child: const GlassSurface.interactive(
            shape: LiquidOval(),
            child: SizedBox.square(
              dimension: 72,
              child: Icon(CupertinoIcons.add, size: 32),
            ),
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

class const RepeatDemo({super.key}) extends StatefulWidget {
  @override
  State<RepeatDemo> createState() => _RepeatDemoState();
}

class _RepeatDemoState() extends State<RepeatDemo> {
  final _motion = CopiesMotion();

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.city,
    plot: LawPlot(
      law: _motion,
      seconds: 5,
      low: 0,
      high: 36,
      rules: const [(0, '0'), (10, '10'), (20, '20'), (30, '30')],
      lines: [
        Line(
          'Copies',
          GlassColors.systemBlue,
          () => _motion.copies.toDouble(),
        ),
      ],
    ),
    child: Copies(_motion),
  );
}

const demo = Demo(
  child: RepeatDemo(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 1.35,
);
