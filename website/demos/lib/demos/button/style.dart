import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WaterNow({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => debugPrint('watering'),
    style: GlassButton.styleFrom(
      backgroundColor: const Color(0xFF2F7D4F),
      foregroundColor: const Color(0xFFF4FFE8),
      shape: const LiquidRoundedSuperellipse(radius: 14),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
    ),
    child: const Text('Water now'),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: WaterNow(),
  backdrop: Backdrop.bloom,
  height: 280,
  zoom: 2.4,
);
