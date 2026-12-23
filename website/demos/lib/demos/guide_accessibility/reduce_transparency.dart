import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ReduceTransparency({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SideBySide(
    left: ('Default', TripScreen()),
    right: (
      'Reduce Transparency',
      GlassTraitsOverride(
        data: GlassTraitsOverrideData(reduceTransparency: true),
        child: TripScreen(),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: ReduceTransparency(),
  frame: DemoFrame.bare,
  height: 440,
);
