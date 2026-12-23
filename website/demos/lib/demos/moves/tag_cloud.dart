import 'package:apple_liquid_glass_example/motion/chips.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TagCloud({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const ChipsSection();
}
// #enddocregion

const demo = Demo(
  child: TagCloud(),
  backdrop: Backdrop.color(Color(0xFFF2F2F7), dark: Color(0xFF0B0B0D)),
  height: 560,
  zoom: 1.75,
  padding: EdgeInsets.zero,
);
