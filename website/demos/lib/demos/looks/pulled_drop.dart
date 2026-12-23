import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/pulled_drop.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PinkDrop({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const PulledDrop(glass: Glass.clear(tint: Color(0x66E0457B)));
}
// #enddocregion

const demo = Demo(
  child: PinkDrop(),
  backdrop: Backdrop.bloom,
  height: 400,
  zoom: 1.9,
  padding: EdgeInsets.zero,
);
