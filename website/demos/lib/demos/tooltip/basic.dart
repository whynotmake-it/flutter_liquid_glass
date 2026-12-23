import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tooltip/_mouse.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DrawingTools({super.key}) extends StatefulWidget {
  @override
  State<DrawingTools> createState() => _DrawingToolsState();
}

class _DrawingToolsState() extends State<DrawingTools> {
  static const _tools = [
    (CupertinoIcons.pencil, 'Pencil', 'P'),
    (CupertinoIcons.paintbrush, 'Brush', 'B'),
    (CupertinoIcons.scissors, 'Cut out', 'C'),
    (CupertinoIcons.eyedropper, 'Pick a color', 'I'),
  ];
  var _tool = 0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      for (final (i, (icon, name, key)) in _tools.indexed)
        GlassTooltip(
          message: name,
          shortcut: Text(key),
          child: GlassButton(
            onPressed: () => setState(() => _tool = i),
            isSelected: i == _tool,
            child: Icon(icon),
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: MouseArrow(child: DrawingTools()),
  backdrop: Backdrop.coast,
  height: 300,
  zoom: 2,
);
