import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BadgeKinds({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    // #docregion look
    children: [
      GlassBadge.count(3),
      GlassBadge.count(1234),
      GlassBadge.text('New'),
      GlassBadge.text('Waiting for you'),
      GlassBadge.indicator(),
    ],
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(child: BadgeKinds(), height: 180, zoom: 2.6);
