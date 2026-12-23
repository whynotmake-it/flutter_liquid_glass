import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/guide_accessibility/_trip.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LargerText({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SideBySide(
    left: ('Default', const TripScreen()),
    right: (
      'Larger text',
      MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(33 / 17),
        ),
        child: const TripScreen(),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: LargerText(),
  frame: DemoFrame.bare,
  height: 440,
);
