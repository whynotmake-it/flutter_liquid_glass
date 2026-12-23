import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const ThreeKinds({super.key}) extends StatelessWidget {
  // #docregion look
  static const _kinds = <(String, LiquidGlassSettings)>[
    ('Regular', LiquidGlassSettings.ios27Regular()),
    ('Clear', LiquidGlassSettings.ios27Clear()),
    (
      'Custom',
      LiquidGlassSettings.custom(
        colorModel: LiquidGlassColorModel.direct(saturation: 1.4),
        refractionHeight: 30,
        refractionAmount: 44,
        lens: LiquidGlassLens(dispersion: -0.2),
        blur: 1.5,
      ),
    ),
  ];
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      ListView(
        children: [
          for (final photo in const [Photo.bloom, Photo.coast, Photo.alpine])
            Image(image: photo.image, height: 420, fit: BoxFit.cover),
        ],
      ),
      IgnorePointer(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 24,
              children: [
                for (final (name, settings) in _kinds)
                  LiquidGlassLayer(
                    settings: settings,
                    child: LiquidGlass(
                      shape: const LiquidRoundedSuperellipse(radius: 52),
                      child: SizedBox.square(
                        dimension: 200,
                        child: Center(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                  color: Color(0x99000000),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: ThreeKinds(), frame: DemoFrame.bare, height: 380);
