import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrialOffer({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      GlassButton(onPressed: () {}, child: const Text('Not now')),
      // #docregion look
      GlassButton.prominent(
        onPressed: () {},
        role: GlassButtonRole.primary,
        subtitle: const Text('Then 24.99 a year'),
        child: const Text('Try a month free'),
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TrialOffer(),
  backdrop: Backdrop.bloom,
  height: 240,
  zoom: 2,
);
