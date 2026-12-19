import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_color.dart';

void main() {
  const settings = GlassOptics();

  test('settings that differ where fake glass draws nothing look alike', () {
    expect(
      FakeGlassLook.of(
        settings.copyWith(
          refractionAmount: 30,
          refractionHeight: 40,
          lens: const LiquidGlassLens(aberration: 1),
        ),
      ),
      FakeGlassLook.of(settings),
    );
    expect(
      FakeGlassLook.of(settings.copyWith(sliderPosition: 2)),
      FakeGlassLook.of(settings.copyWith(sliderPosition: 1)),
    );
  });

  test('settings that differ where fake glass draws look different', () {
    for (final other in [
      settings.copyWith(blur: 4),
      settings.copyWith(sliderPosition: 0.5),
      settings.copyWith(reduceTransparency: true),
    ]) {
      expect(FakeGlassLook.of(other), isNot(FakeGlassLook.of(settings)));
    }
  });

  test('a look blur and the same blur given look different: only the look '
      'grows with the glass', () {
    const regular = WornColorModel.direct(
      blursAs: Ios27RegularLook(brightness: Brightness.light),
    );
    final base = ios27RegularBlur(0);
    final given = FakeGlassLook.of(settings.copyWith(blur: base));
    expect(given, isNot(FakeGlassLook.of(settings)));
    expect(
      FakeGlassLook.of(settings).blurBy
          .blurSigmaAt(regular, 3, shapeShortSide: 150),
      greaterThan(given.blurBy.blurSigmaAt(regular, 3, shapeShortSide: 150)),
    );
  });
}
