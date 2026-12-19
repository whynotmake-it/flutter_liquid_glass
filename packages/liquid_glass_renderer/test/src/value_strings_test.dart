import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';

void main() {
  test('values print their fields by the names their constructors take', () {
    expect(
      const LiquidGlassContentBend(amount: 2, depth: 9).toString(),
      'LiquidGlassContentBend(amount: 2.0, depth: 9.0)',
    );
    expect(
      const GlassOptics().toString(),
      allOf(
        startsWith('GlassOptics(refractionHeight: '),
        contains('sliderPosition: 0.0, blur: null)'),
      ),
    );
    expect(
      const LiquidGlassLens(pull: 9, pullDepth: 36).toString(),
      startsWith('LiquidGlassLens(pull: 9.0, pullDepth: 36.0, '),
    );
    expect(
      const GlassAppearance(
        colorModel: GlassColorModel.direct(brightness: Brightness.light),
      ).toString(),
      startsWith('GlassAppearance(tint: '),
    );
    expect(
      const LiquidGlassSettings.ios27Regular().toString(),
      'LiquidGlassSettings.ios27Regular()',
    );
    expect(
      const LiquidGlassSettings.ios27SwitchThumb(lift: 0.5).toString(),
      'LiquidGlassSettings.ios27SwitchThumb(lift: 0.5)',
    );
    expect(
      const Ios27LensLook(
        brightness: Brightness.dark,
      ).toString(),
      'Ios27LensLook(brightness: Brightness.dark)',
    );
    expect(
      const Ios27LensLook.small(
        brightness: Brightness.light,
      ).toString(),
      'Ios27LensLook.small(brightness: Brightness.light)',
    );
  });
}
