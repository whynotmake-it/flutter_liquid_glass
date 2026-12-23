import 'package:apple_liquid_glass_example/motion/peek.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/moves/_gallery.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PeekAndReact({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const GallerySections(
    title: 'Dunes',
    slivers: [SliverToBoxAdapter(child: PeekSection())],
  );
}
// #enddocregion

const demo = Demo(
  child: PeekAndReact(),
  frame: DemoFrame.phone,
  height: 580,
);
