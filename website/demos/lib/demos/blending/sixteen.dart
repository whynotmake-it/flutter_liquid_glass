import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/refraction/_specimens.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Wreaths({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      LiquidGlassLayer(child: Wreath(drops: 16)),
      LiquidGlassLayer(child: Wreath(drops: 20)),
      Stack(
        children: [
          LiquidGlassLayer(child: Wreath(drops: 20, to: 10)),
          LiquidGlassLayer(child: Wreath(drops: 20, from: 10)),
        ],
      ),
    ],
  );
}

/// The drops [from] to [to] of a ring of [drops], in one blend group.
class const Wreath({
  required final int drops,
  final int from = 0,
  final int? to,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassBlendGroup(
    blend: 24,
    child: SizedBox.square(
      dimension: 228,
      child: Stack(
        children: [
          for (var drop = from; drop < (to ?? drops); drop++)
            Align(
              alignment: Alignment(
                0.82 * math.sin(drop / drops * 2 * math.pi),
                -0.82 * math.cos(drop / drops * 2 * math.pi),
              ),
              child: const LiquidGlass(
                shape: LiquidOval(),
                child: SizedBox.square(dimension: 44),
              ),
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  frame: DemoFrame.bare,
  height: 300,
  child: Specimens(
    labels: [
      '16 drops, one layer',
      '20 drops, one layer',
      '20 drops, two layers',
    ],
    paper: Backdrop.bloom,
    tile: Size(228, 228),
    child: Wreaths(),
  ),
);
