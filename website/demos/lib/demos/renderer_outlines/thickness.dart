import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/refraction/_specimens.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Thicknesses({super.key}) extends StatelessWidget {
  static final _flower = Path()
    ..addPolygon([
      for (var angle = 0.0; angle < 2 * math.pi; angle += math.pi / 90)
        const Offset(72, 72) +
            Offset.fromDirection(angle, 60 + 9 * math.sin(6 * angle)),
    ], true);

  // #docregion look
  static final _fields = [
    for (final thickness in const [15.0, 35.0, 60.0, null])
      LiquidGlassField.fromPath(_flower, thickness: thickness),
  ];
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 36,
    children: [
      for (final field in _fields)
        LiquidGlassLayer(
          field: field,
          settings: const LiquidGlassSettings.ios27Clear(),
          child: const LiquidGlass(
            shape: LiquidRoundedRectangle(radius: 0),
            child: SizedBox.square(dimension: 144),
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
    labels: ['15', '35', '60', 'null'],
    at: Offset(-96, -64),
    child: Thicknesses(),
  ),
);
