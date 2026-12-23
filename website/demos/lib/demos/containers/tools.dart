import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SketchTools({super.key}) extends StatefulWidget {
  @override
  State<SketchTools> createState() => _SketchToolsState();
}

class _SketchToolsState() extends State<SketchTools> {
  static const _tools = [
    (CupertinoIcons.pencil, 'Pencil', Color(0xE63478F6)),
    (CupertinoIcons.paintbrush_fill, 'Brush', Color(0xE6FF7A1A)),
    (CupertinoIcons.scribble, 'Marker', Color(0xE6E0359A)),
    (CupertinoIcons.drop_fill, 'Fill', Color(0xE61BA39C)),
    (CupertinoIcons.lasso, 'Select', Color(0xE68B5CF6)),
  ];
  int? _held;

  void _pick(int tool) => setState(() => _held = _held == tool ? null : tool);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassContainer(
    spacing: 12,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, (icon, name, color)) in _tools.indexed) ...[
          if (index > 0) SizedBox(width: _splits(index) ? 14 : 0),
          GlassIsland(
            id: index,
            union: switch (_held) {
              final held? when index == held => null,
              final held? when index > held => #after,
              _ => #before,
            },
            interactive: true,
            glass: Glass.regular(tint: index == _held ? color : null),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pick(index),
              child: Semantics(
                button: true,
                selected: index == _held,
                label: name,
                child: SizedBox.square(dimension: 56, child: Icon(icon)),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  bool _splits(int index) => index == _held || index - 1 == _held;
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SketchTools(),
  backdrop: Backdrop.dunes,
  height: 280,
  zoom: 1.9,
);
