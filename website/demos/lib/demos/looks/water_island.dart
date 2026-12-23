import 'package:apple_liquid_glass_example/looks/water_island.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FernValve({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const WaterIsland();
}
// #enddocregion

const demo = Demo(
  child: FernValve(),
  backdrop: Backdrop.aurora,
  height: 340,
  zoom: 2,
);
