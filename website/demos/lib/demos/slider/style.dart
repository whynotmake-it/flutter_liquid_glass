import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Dimmer({super.key}) extends StatefulWidget {
  @override
  State<Dimmer> createState() => _DimmerState();
}

class _DimmerState() extends State<Dimmer> {
  var _light = 0.6;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSlider(
    value: _light,
    onChanged: (light) => setState(() => _light = light),
    semanticLabel: 'Reading lamp',
    style: GlassSlider.styleFrom(
      activeTrackColor: const Color(0xFFFF9F0A),
      inactiveTrackColor: const Color(0x40FF9F0A),
      thumbColor: const Color(0xFFFFF3D6),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 280, child: Dimmer()),
  height: 300,
  zoom: 2.2,
);
