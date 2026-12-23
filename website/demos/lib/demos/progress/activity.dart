import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Waiting({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      GlassActivityIndicator(size: GlassActivityIndicatorSize.small),
      GlassActivityIndicator(),
      GlassActivityIndicator(size: GlassActivityIndicatorSize.large),
      GlassActivityIndicator(
        size: GlassActivityIndicatorSize.large,
        label: Text('Finding trains'),
        currentValueLabel: Text('3 of 7 operators'),
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 400, child: Waiting()),
  height: 240,
  zoom: 1.7,
);
