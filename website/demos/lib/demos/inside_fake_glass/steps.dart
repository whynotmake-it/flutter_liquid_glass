import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const FakeGlassInSteps({super.key}) extends StatelessWidget {
  static const _blur = LiquidGlassSettings.custom(
    blur: 5,
    colorModel: LiquidGlassColorModel.direct(
      saturation: 1,
      transmissionGamma: 1,
      glintStrength: 0,
      contourStrength: 0,
      bevelShadowStrength: 0,
    ),
  );
  static const _color = LiquidGlassSettings.custom(
    blur: 5,
    colorModel: LiquidGlassColorModel.direct(
      saturation: 1.6,
      transmissionGamma: 0.5,
      glintStrength: 0,
      contourStrength: 0,
      bevelShadowStrength: 0,
    ),
  );
  static const _edge = LiquidGlassSettings.custom(
    blur: 5,
    colorModel: LiquidGlassColorModel.direct(
      saturation: 1.6,
      transmissionGamma: 0.5,
    ),
  );

  @override
  Widget build(BuildContext context) => LiquidGlassTheme.merge(
    fallback: LiquidGlassFallback.always,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        for (final settings in const [_blur, _color, _edge])
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Image(
                    image: Photo.coast.image,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.35, 0.1),
                  ),
                ),
                LiquidGlassLayer(
                  settings: settings,
                  child: const LiquidGlass(
                    shape: LiquidRoundedSuperellipse(radius: 40),
                    child: SizedBox(width: 190, height: 170),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: FakeGlassInSteps(),
  height: 270,
  padding: EdgeInsets.zero,
);
