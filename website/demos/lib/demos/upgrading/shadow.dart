import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
const cards = [
  GlassCard('ios27Regular()', settings: LiquidGlassSettings.ios27Regular()),
  GlassCard(
    'castsShadow: false',
    settings: LiquidGlassSettings.ios27Regular(castsShadow: false),
  ),
];
// #enddocregion

class const GlassCard(
  final String label, {
  super.key,
  required final LiquidGlassSettings settings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: settings,
    child: LiquidGlass(
      shape: const LiquidRoundedSuperellipse(radius: 40),
      child: SizedBox(
        width: 280,
        height: 170,
        child: Center(
          child: Text(
            label,
            style: const TextStyle(fontSize: 19, color: Color(0xFF14211C)),
          ),
        ),
      ),
    ),
  );
}

const demo = Demo(
  child: Wrap(
    spacing: 48,
    runSpacing: 48,
    alignment: WrapAlignment.center,
    children: cards,
  ),
  backdrop: Backdrop.color(Color(0xFFE9EFEA)),
  brightness: Brightness.light,
  height: 290,
);
