import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

const demo = Demo(child: Disabled(), height: 200, zoom: 2);

// #docregion
class const Disabled({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 32,
    children: [
      GlassSwitch(value: true, onChanged: null),
      GlassSwitch(value: false, onChanged: null),
    ],
  );
}
// #enddocregion
