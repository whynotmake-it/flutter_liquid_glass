import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';

const _direct = WornColorModel.direct(
  blursAs: Ios27RegularLook(brightness: Brightness.light),
);

void main() {
  test('the blur floor blurs at half resolution on a 2x display or more', () {
    const settings = GlassOptics();
    for (final dpr in [2.0, 2.25, 2.625, 3.0, 3.5, 4.0]) {
      final sigma = settings.blurBy.blurSigmaAt(
        _direct,
        dpr,
        shapeShortSide: 1,
      );
      expect(
        ImpellerBlur.deviceSigma(sigma, dpr),
        greaterThanOrEqualTo(ImpellerBlur.halfResolutionSigma),
        reason: 'at $dpr',
      );
    }
  });

  test('the blur floor leaves the smallest blur pass alone at 3x', () {
    expect(
      const GlassOptics().blurBy.blurSigmaAt(
        _direct,
        3,
        shapeShortSide: 1,
      ),
      minBlurSigma,
    );
  });

  test('the fitted blur and the recipe take the slider on its steps alike', () {
    for (final (off, on) in [(0.52, 0.5), (0.92, 0.9), (1.4, 1.0)]) {
      for (final settings in [
        GlassOptics(sliderPosition: off),
        GlassOptics.ios27Clear(sliderPosition: off),
      ]) {
        final stepped = settings.copyWith(sliderPosition: on);
        expect(settings.drawnSliderPosition, on);
        expect(
          settings.blurBy.blurSigmaAt(_direct, 3, shapeShortSide: 64),
          stepped.blurBy.blurSigmaAt(_direct, 3, shapeShortSide: 64),
        );
      }
    }
  });

  test('glass blurs at every size exactly where its sigma is above zero', () {
    for (final blur in [null, 0.0, 2.0]) {
      for (final reduceTransparency in [false, true]) {
        for (final slider in [0.0, 0.5, 1.0]) {
          for (final variant in GlassVariant.values) {
            final system = (
              slider: slider,
              reduceTransparency: reduceTransparency,
            );
            final look = _lookOf(variant);
            final blurs = glassBlurs(
              blur: blur,
              system: system,
              blursAs: look,
            );
            for (final side in [null, 20.0, 64.0, 200.0]) {
              expect(
                glassBlurSigma(
                      blur: blur,
                      system: system,
                      blursAs: look,
                      devicePixelRatio: 3,
                      shapeShortSide: side,
                    ) >
                    0,
                blurs,
                reason: '$blur $system $variant $side',
              );
            }
          }
        }
      }
    }
  });
}

GlassLook _lookOf(GlassVariant variant) => switch (variant) {
  GlassVariant.regular => const Ios27RegularLook(
    brightness: Brightness.light,
  ),
  GlassVariant.clear =>
    const Ios27ClearLook(brightness: Brightness.light) as GlassLook,
};
