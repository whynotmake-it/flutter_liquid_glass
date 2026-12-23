import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Sizes({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      // #docregion look
      for (final size in GlassControlSize.values)
        GlassButton(
          onPressed: () {},
          style: GlassButton.styleFrom(controlSize: size),
          child: const Text('Add stop'),
        ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Sizes(),
  backdrop: Backdrop.alpine,
  height: 240,
  zoom: 1.9,
  narrowest: 380,
);
