import 'package:apple_liquid_glass_example/scenes/pads_page.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/moves/_gallery.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Pads({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const GalleryStage(child: PadsPage());
}
// #enddocregion

const demo = Demo(
  child: Pads(),
  frame: DemoFrame.phone,
  brightness: Brightness.dark,
);
