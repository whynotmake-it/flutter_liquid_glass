import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Swatch(
  final String name, {
  final List<LiquidGlassShadow> shadows = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: LiquidGlassSettings.custom(
      colorModel: const LiquidGlassColorModel.ios27Regular(),
      shadows: shadows,
    ),
    child: LiquidGlass(
      shape: const LiquidRoundedSuperellipse(radius: 30),
      child: SizedBox(
        width: 180,
        height: 130,
        child: Center(
          child: Text(
            name,
            style: const TextStyle(fontSize: 18, color: Color(0xFF1C2A26)),
          ),
        ),
      ),
    ),
  );
}

// #docregion look
const swatches = [
  Swatch('No shadow'),
  Swatch(
    'Contact',
    shadows: [
      LiquidGlassShadow(
        color: Color(0x33000000),
        offset: Offset(0, 2),
        blurRadius: 6,
      ),
    ],
  ),
  Swatch(
    'Lifted',
    shadows: [
      LiquidGlassShadow(
        color: Color(0x3D0B3A2E),
        offset: Offset(0, 18),
        blurRadius: 36,
        spreadRadius: -6,
      ),
    ],
  ),
];
// #enddocregion look
// #enddocregion

const demo = Demo(
  child: Wrap(
    spacing: 44,
    runSpacing: 44,
    alignment: WrapAlignment.center,
    children: swatches,
  ),
  backdrop: Backdrop.color(Color(0xFFDCEBE4)),
  brightness: Brightness.light,
  height: 280,
);
