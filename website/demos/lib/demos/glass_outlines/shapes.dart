import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Shapes({super.key}) extends StatelessWidget {
  Widget _sample(String name, LiquidShape shape) => GlassSurface(
    shape: shape,
    child: SizedBox(
      width: 124,
      height: 92,
      child: Center(child: Text(name, style: const TextStyle(fontSize: 14))),
    ),
  );

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 18,
    runSpacing: 18,
    children: [
      // #docregion look
      _sample('Capsule', LiquidRoundedSuperellipse.capsule),
      _sample('Radius 24', const LiquidRoundedSuperellipse(radius: 24)),
      _sample(
        '36 over 12',
        const LiquidRoundedSuperellipse.vertical(top: 36, bottom: 12),
      ),
      _sample('Circular 24', const LiquidRoundedRectangle(radius: 24)),
      _sample('Oval', const LiquidOval()),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Shapes(),
  backdrop: Backdrop.coast,
  height: 420,
  zoom: 1.6,
);
