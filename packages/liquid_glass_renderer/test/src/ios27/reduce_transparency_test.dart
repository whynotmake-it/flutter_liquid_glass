import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_measures.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';

void main() {
  const reduced = GlassOptics.ios27Regular(reduceTransparency: true);

  test('Reduce Transparency is a setting of its own', () {
    const regular = GlassOptics.ios27Regular();
    expect(reduced, isNot(regular));
    expect(reduced.hashCode, isNot(regular.hashCode));
    expect(regular.copyWith(reduceTransparency: true), reduced);
    expect(reduced.copyWith(sliderPosition: 0.5).reduceTransparency, isTrue);
    expect(reduced.toString(), contains('reduceTransparency: true'));
    expect(
      const GlassOptics.ios27Clear(reduceTransparency: true),
      isNot(const GlassOptics.ios27Clear()),
    );
  });

  test('glass under Reduce Transparency refracts nothing', () {
    expect(reduced.drawnRefractionAmount, 0);
    expect(reduced.drawnRefractionHeight, 0);
    expect(const GlassOptics.ios27Regular().drawnRefractionAmount, 60);
  });

  test('the one blur of glass under Reduce Transparency is its recipe deep '
      'blur, as Impeller is asked for it, and a blur given still wins', () {
    const system = (slider: 0.0, reduceTransparency: true);
    for (final (variant, side) in [
      (GlassVariant.regular, 44.0),
      (GlassVariant.regular, 150.0),
      (GlassVariant.clear, 80.0),
    ]) {
      final blur = ios27Recipe(
        variant: variant,
        brightness: Brightness.light,
        shortSide: side,
        reduceTransparency: true,
      ).blur;
      expect(
        glassBlurSigma(
          blur: null,
          system: system,
          blursAs: switch (variant) {
            GlassVariant.regular => const Ios27RegularLook(
              brightness: Brightness.light,
            ),
            GlassVariant.clear => const Ios27ClearLook(
              brightness: Brightness.light,
            ) as GlassLook,
          },
          devicePixelRatio: 3,
          shapeShortSide: side,
        ),
        closeTo(
          blur.radius * ios27BlurUnit / ImpellerBlur.deliveredFraction,
          1e-9,
        ),
        reason: '$variant at $side',
      );
    }
    expect(
      glassBlurSigma(
        blur: 6,
        system: system,
        blursAs: const Ios27RegularLook(
          brightness: Brightness.light,
        ),
        devicePixelRatio: 3,
      ),
      6,
    );
  });
}
