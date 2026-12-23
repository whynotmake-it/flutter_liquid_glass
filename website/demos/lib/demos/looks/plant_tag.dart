import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/plant_tag.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BenchTools({super.key}) extends StatelessWidget {
  static final _style = GlassTooltipStyle(
    builder: (context, details) => PlantTag(details: details),
  );
  static const _tools = [
    (CupertinoIcons.drop_fill, 'Water', 'W'),
    (CupertinoIcons.scissors, 'Prune the dry leaves', 'P'),
    (CupertinoIcons.camera_fill, 'Add to the diary', 'D'),
  ];

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      for (final (icon, name, key) in _tools)
        GlassTooltip(
          message: name,
          shortcut: Text(key),
          style: _style,
          child: GlassButton(
            onPressed: () {},
            semanticLabel: name,
            child: Icon(icon),
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, -0.3), child: BenchTools()),
  backdrop: Backdrop.bloom,
  height: 340,
  zoom: 2.2,
);
