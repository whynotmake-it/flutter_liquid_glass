import 'package:apple_liquid_glass_example/motion/grid_list.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/moves/_gallery.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SkyTiles({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const GallerySections(
    title: 'Sky',
    slivers: [SliverToBoxAdapter(child: GridListSection())],
  );
}
// #enddocregion

const demo = Demo(
  child: SkyTiles(),
  frame: DemoFrame.phone,
  height: 650,
);
