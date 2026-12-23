import 'package:apple_liquid_glass_example/scenes/lava_page.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/moves/_gallery.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LavaLamp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const GalleryStage(child: LavaPage());
}
// #enddocregion

const demo = Demo(
  child: LavaLamp(),
  frame: DemoFrame.phone,
  brightness: Brightness.dark,
);
