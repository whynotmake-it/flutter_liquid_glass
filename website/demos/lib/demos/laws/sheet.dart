import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BareSheet(final SheetMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<BareSheet> createState() => _BareSheetState();
}

class _BareSheetState() extends State<BareSheet> {
  static const _peek = GlassSheetDetent.height(98);

  late double _height;

  late final _interactions = [
    DragInteraction(
      axis: Axis.vertical,
      onStart: (drag) => widget.motion
        ..press(drag.time)
        ..dragStart(drag.time, 0),
      onUpdate: (drag) =>
          widget.motion.dragUpdate(drag.time, drag.translation.dy),
      onEnd: (drag) => widget.motion.dragEnd(drag.time, drag.velocity.dy),
      onCancel: widget.motion.dragCancel,
    ),
  ];
  // #docregion frame
  late final _glass = widget.motion.select(
    (sheet) => GlassFrame(
      shape: LiquidRoundedSuperellipse(
        radius: sheet.topRadiusFor(28) * sheet.scale,
      ),
      rect: sheet.visibleRect(_height),
    ),
  );
  late final _fill = widget.motion.select((sheet) => sheet.fill);
  late final _top = widget.motion.select(
    (sheet) => sheet.visibleRect(_height).top,
  );
  // #enddocregion frame

  @override
  void initState() {
    super.initState();
    widget.motion.open(widget.motion.clock.now);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: LayoutBuilder(
      builder: (context, constraints) {
        _height = constraints.maxHeight;
        widget.motion.layout(
          widget.motion.clock.now,
          SheetLayout(
            size: constraints.biggest,
            detents: const [
              _peek,
              GlassSheetDetent.medium,
              GlassSheetDetent.large,
            ],
            selected: _peek,
          ),
        );
        return InputRegion(
          interactions: _interactions,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GlassSurface.live(
                role: GlassRole.panel,
                frame: _glass,
                child: MotionTransition(
                  opacity: _fill,
                  child: ColoredBox(
                    color: GlassColors.systemBackground.resolveFrom(context),
                  ),
                ),
              ),
              MotionTransition(translateY: _top, child: const RouteNote()),
            ],
          ),
        );
      },
    ),
  );
}
// #enddocregion

class const RouteNote({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 7),
      DecoratedBox(
        decoration: BoxDecoration(
          color: GlassColors.tertiaryLabel.resolveFrom(context),
          borderRadius: BorderRadius.circular(3),
        ),
        child: const SizedBox(width: 36, height: 5),
      ),
      const SizedBox(height: 12),
      const Text(
        'Harbour to lighthouse',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      const Text('4.1 km on foot'),
    ],
  );
}

class const SheetDemo({super.key}) extends StatefulWidget {
  @override
  State<SheetDemo> createState() => _SheetDemoState();
}

class _SheetDemoState() extends State<SheetDemo> {
  final _motion = SheetMotion.presented();

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.coast,
    plot: LawPlot(
      law: _motion,
      seconds: 1.5,
      lines: [
        Line('Height', GlassColors.systemBlue, () {
          final heights = _motion.heights;
          return heights.isEmpty ? 0 : _motion.height / heights.last;
        }),
        Line('Dock', GlassColors.systemOrange, () => _motion.dock),
        Line('Fill', GlassColors.systemPink, () => _motion.fill),
      ],
    ),
    child: BareSheet(_motion),
  );
}

const demo = Demo(
  child: SheetDemo(),
  frame: DemoFrame.bare,
  height: 420,
  zoom: 1.35,
);
