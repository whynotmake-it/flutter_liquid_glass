import 'package:apple_liquid_glass_example/greenhouse/greenhouse_page.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/apps/_example.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Greenhouse({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const ExampleStage(child: GreenhousePage());
}
// #enddocregion

const demo = Demo(
  child: Greenhouse(),
  frame: DemoFrame.phone,
  brightness: Brightness.light,
);
