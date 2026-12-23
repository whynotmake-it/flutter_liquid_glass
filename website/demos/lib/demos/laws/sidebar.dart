import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ToolPanel(final TabSidebarMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<ToolPanel> createState() => _ToolPanelState();
}

class _ToolPanelState() extends State<ToolPanel> {
  static const _tools = [
    (CupertinoIcons.crop, 'Crop'),
    (CupertinoIcons.sun_max, 'Light'),
    (CupertinoIcons.drop, 'Color'),
    (CupertinoIcons.wand_stars, 'Fix'),
  ];

  var _open = false;

  late final _glass = widget.motion.select((motion) {
    final across = motion.across.valueAt(motion.now);
    final down = motion.down.valueAt(motion.now);
    return GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 24),
      rect: Rect.fromLTWH(
        0,
        0,
        lerpDouble(212, 132, across)!,
        lerpDouble(48, 204, down)!,
      ),
    );
  });
  late final _places = [
    for (var i = 0; i < _tools.length; i++)
      widget.motion.select(
        (motion) => Offset(
          lerpDouble(i * 48.0 + 10, 12, motion.across.valueAt(motion.now))!,
          lerpDouble(0, i * 48.0 + 6, motion.down.valueAt(motion.now))!,
        ),
      ),
  ];
  late final _names = widget.motion.select(
    (motion) => motion.down.valueAt(motion.now).clamp(0.0, 1.0),
  );

  void _toggle() {
    _open = !_open;
    widget.motion.morph(widget.motion.clock.now, toSidebar: _open);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: SizedBox(
        width: 212,
        height: 212,
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassSurface.live(
                frame: _glass,
                child: const SizedBox.expand(),
              ),
            ),
            for (final (i, (icon, name)) in _tools.indexed)
              MotionTransition(
                offset: _places[i],
                child: SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      SizedBox(width: 44, child: Icon(icon, size: 22)),
                      MotionTransition(opacity: _names, child: Text(name)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion

class const SidebarDemo({super.key}) extends StatefulWidget {
  @override
  State<SidebarDemo> createState() => _SidebarDemoState();
}

class _SidebarDemoState() extends State<SidebarDemo> {
  final _motion = TabSidebarMotion(side: 132);

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      seconds: 1,
      lines: [
        Line('Across', GlassColors.systemBlue, () {
          return _motion.across.valueAt(_motion.now);
        }),
        Line('Down', GlassColors.systemOrange, () {
          return _motion.down.valueAt(_motion.now);
        }),
      ],
    ),
    child: ToolPanel(_motion),
  );
}

const demo = Demo(
  child: SidebarDemo(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 1.35,
);
