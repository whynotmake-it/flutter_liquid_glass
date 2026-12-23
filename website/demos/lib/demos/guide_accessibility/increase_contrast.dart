import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const IncreaseContrast({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SideBySide(
    left: ('Default', TripScreen()),
    right: (
      'Increase Contrast',
      GlassTraitsOverride(
        data: GlassTraitsOverrideData(highContrast: true),
        child: TripScreen(),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: IncreaseContrast(),
  frame: DemoFrame.bare,
  height: 440,
);
