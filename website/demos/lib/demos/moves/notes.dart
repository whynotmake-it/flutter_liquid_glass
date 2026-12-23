import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/motion/notes.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Notes({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GlassDynamicColor.resolve(
      GlassColors.systemGroupedBackground,
      context,
    ),
    child: const CustomScrollView(slivers: [NotesSection()]),
  );
}
// #enddocregion

const demo = Demo(
  child: Notes(),
  frame: DemoFrame.bare,
  height: 560,
  zoom: 1.65,
);
