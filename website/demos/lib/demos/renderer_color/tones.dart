import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/refraction/_specimens.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Tones({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 40,
    children: [
      for (var ground = 0; ground < 4; ground++)
        const LiquidGlassLayer(
          child: LiquidGlass(
            tint: Color(0xFFFF9500),
            shape: LiquidRoundedSuperellipse(radius: 40),
            child: SizedBox.square(dimension: 140),
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  frame: DemoFrame.bare,
  height: 240,
  child: Specimens(
    labels: ['over black', 'over dark gray', 'over light gray', 'over white'],
    papers: [
      Backdrop.color(Color(0xFF000000)),
      Backdrop.color(Color(0xFF555555)),
      Backdrop.color(Color(0xFFAAAAAA)),
      Backdrop.color(Color(0xFFFFFFFF)),
    ],
    child: Tones(),
  ),
);
