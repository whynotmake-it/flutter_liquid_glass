import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const ThemedCard(
  final String label, {
  final double? sliderPosition,
  final bool? highContrast,
  final bool? reduceTransparency,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassTheme.merge(
    sliderPosition: sliderPosition,
    highContrast: highContrast,
    reduceTransparency: reduceTransparency,
    child: LiquidGlassLayer(
      child: LiquidGlass(
        shape: const LiquidRoundedSuperellipse(radius: 32),
        child: SizedBox(
          width: 162,
          height: 150,
          child: Center(child: CardLabel(label)),
        ),
      ),
    ),
  );
}

const cards = [
  ThemedCard('Clear'),
  ThemedCard('Tinted', sliderPosition: 1),
  ThemedCard('Increase\nContrast', highContrast: true),
  ThemedCard('Reduce\nTransparency', reduceTransparency: true),
];
// #enddocregion

class const CardLabel(final String text, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: switch (LiquidGlassTheme.of(context).brightness) {
        Brightness.dark => const Color(0xFFFFFFFF),
        _ => const Color(0xFF101815),
      },
    ),
  );
}

const demo = Demo(
  child: Wrap(
    spacing: 16,
    runSpacing: 16,
    alignment: WrapAlignment.center,
    children: cards,
  ),
  backdrop: Backdrop.type,
  height: 280,
);
