import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:material_ui/material_ui.dart';

import '../shared.dart';
import 'ios27_native_faces.dart';

void main() {
  testWidgets('glass over a plain color shows the face native glass of its '
      'size shows', (tester) async {
    useView(tester, nativeFaceView);
    final off = <String>[];
    for (final face in nativeFaceCases) {
      final (brightness, size, slider, page, native, tint) = face;
      await tester.pumpWidget(
        nativeFaceScene(brightness, size, slider, page, tint: tint),
      );
      await tester.pump();
      final drawn = await nativeFaceCentre(tester);
      if (nativeFaceMiss(drawn, native) > nativeFaceTolerance) {
        off.add(nativeFaceReport(face, drawn));
      }
      await tester.pumpWidget(const SizedBox());
    }
    expect(off, isEmpty, reason: off.join('\n'));
  }, skip: skipProperGlassTests);

  testWidgets('Increase Contrast reaches the face glass draws', (
    tester,
  ) async {
    useView(tester, nativeFaceView);
    const black = Color(0xFF000000);
    Future<List<int>> centre(
      GlassOptics settings,
      GlassAppearance appearance,
    ) async {
      await tester.pumpWidget(
        nativeFaceGlass(settings, appearance, nativeControl, black),
      );
      await tester.pump();
      final drawn = await nativeFaceCentre(tester);
      await tester.pumpWidget(const SizedBox());
      return drawn;
    }

    for (final (variant, brightness) in [
      (GlassVariant.regular, Brightness.light),
      (GlassVariant.regular, Brightness.dark),
      (GlassVariant.clear, Brightness.light),
    ]) {
      final drawn = <List<int>>[];
      for (final highContrast in [false, true]) {
        final (settings, appearance) = variant == GlassVariant.clear
            ? (
                const GlassOptics.ios27Clear(),
                GlassAppearance(
                  colorModel: Ios27ClearLook(
                    brightness: Brightness.light,
                    highContrast: highContrast,
                  ),
                ),
              )
            : (
                const GlassOptics.ios27Regular(),
                GlassAppearance(
                  colorModel: Ios27RegularLook(
                    brightness: brightness,
                    highContrast: highContrast,
                  ),
                ),
              );
        final face = ios27Recipe(
          variant: variant,
          brightness: brightness,
          shortSide: nativeControl.height,
          highContrast: highContrast,
        ).face;
        final fill = face.fill;
        final wanted = [
          for (final channel in [fill.r, fill.g, fill.b])
            ((face.black * (1 - fill.a) + channel * fill.a).clamp(0.0, 1.0) *
                    255)
                .round(),
        ];
        final colour = await centre(settings, appearance);
        for (var channel = 0; channel < 3; channel++) {
          expect(
            colour[channel],
            closeTo(wanted[channel], 2),
            reason:
                '$variant ${brightness.name} over black, '
                'highContrast $highContrast: drew $colour, '
                'the recipe gives $wanted',
          );
        }
        drawn.add(colour);
      }
      expect(drawn.first, isNot(drawn.last), reason: '$variant $brightness');
    }
  }, skip: skipProperGlassTests);

  testWidgets('a shape that grows takes the face of its new size', (
    tester,
  ) async {
    useView(tester, nativeFaceView);
    const white = Color(0xFFFFFFFF);
    Future<int> face(Size size) async {
      await tester.pumpWidget(
        nativeFaceScene(Brightness.dark, size, 0, white),
      );
      await tester.pump();
      return (await nativeFaceCentre(tester)).first;
    }

    for (final size in [
      nativeControl,
      nativePanel,
      nativeToolbar,
      nativeControl,
    ]) {
      final native = nativeFaceOf(Brightness.dark, size, 0, white);
      expect(
        await face(size),
        closeTo(nativeFaceLevels(native).first, nativeFaceTolerance),
        reason: '$size',
      );
    }
  }, skip: skipProperGlassTests);

  test('glass up to 64 points and from 160 points wears one model each', () {
    for (final brightness in Brightness.values) {
      final model = Ios27RegularLook(brightness: brightness);
      expect(identical(model.wornAt(20), model.wornAt(64)), isTrue);
      expect(identical(model.wornAt(160), model.wornAt(900)), isTrue);
      expect(identical(model.wornAt(175), model.wornAt(192)), isTrue);
      expect(model.wornAt(159), isNot(model.wornAt(160)));
      expect(model.wornAt(64), isNot(model.wornAt(192)));
      expect(model.wornAt(100), model.wornAt(100));
      expect(model.wornAt(100), isNot(model.wornAt(120)));
      expect(
        recipeOf((model.wornAt(64) as WornRecipe).look, (
          slider: 0,
          reduceTransparency: false,
        )).bleed.opacity,
        0,
      );
    }
    const clear = Ios27ClearLook(
      brightness: Brightness.light,
    );
    expect(identical(clear.wornAt(40), clear.wornAt(64)), isTrue);
    expect(identical(clear.wornAt(160), clear.wornAt(400)), isTrue);
    const direct = GlassColorModel.direct(brightness: Brightness.light);
    expect(direct.wornAt(40), direct.wornAt(400));
    expect(direct.wornAt(40), isA<WornDirect>());
  });

  test('a lifted lens wears one model at every size it takes', () {
    for (final brightness in Brightness.values) {
      for (final lens in [
        Ios27LensLook(brightness: brightness),
        Ios27LensLook.small(brightness: brightness),
      ]) {
        final worn = lens.wornAt(37);
        for (final side in [44.0, 57.0, 70.0, 114.0]) {
          expect(identical(lens.wornAt(side), worn), isTrue);
        }
        expect(
          worn.blursAs,
          Ios27RegularLook(brightness: brightness),
        );
      }
    }
  });

  test('a grey tint takes its own tones, a color the tones of its scheme', () {
    const light = Ios27RegularLook(
      brightness: Brightness.light,
    );
    const dark = Ios27RegularLook(
      brightness: Brightness.dark,
    );
    const clear = Ios27ClearLook(
      brightness: Brightness.light,
    );
    const white = Color(0xFFFFFFFF);
    const grey = Color(0x80808080);
    // The tone of channel [c] of a tint over a face of luminance [face].
    double tone(WornColorModel worn, double c, double face) {
      final law = (worn as WornRecipe).look.tintLaw;
      final low = law.lowScale * c + law.lowBias;
      final high = law.highScale * c + law.highBias;
      return (low < law.lowFloor ? law.lowFloor : low) +
          (high - (low < law.lowFloor ? law.lowFloor : low)) * face;
    }

    for (final model in [light, dark, clear]) {
      final tinted = model.wornAt(200, tint: white);
      // A grey tint g over black: 1.1875 g - 0.25.
      expect(tone(tinted, 1, 0), closeTo(0.9375, 1e-9));
      expect(tone(tinted, grey.g, 0), closeTo(0.346, 1e-3));
      expect(
        identical(
          model.wornAt(200, tint: white),
          model.wornAt(300, tint: grey),
        ),
        isTrue,
      );
      expect(model.wornAt(200, tint: white), isNot(model.wornAt(200)));
      expect(
        identical(
          model.wornAt(200, tint: const Color(0x00808080)),
          model.wornAt(200),
        ),
        isTrue,
      );
    }
    // A color runs between its two tones.
    const blue = Color(0xFF007AFF);
    final onLight = light.wornAt(200, tint: blue);
    expect(tone(onLight, blue.g, 0), closeTo(0.2502, 1e-3));
    expect(tone(onLight, blue.b, 0), closeTo(0.6, 1e-3));
    expect(tone(onLight, blue.g, 1), closeTo(0.4784, 1e-3));
    final onDark = dark.wornAt(200, tint: blue);
    expect(tone(onDark, blue.g, 0), closeTo(0.4651, 1e-3));
    expect(tone(onDark, blue.r, 1), closeTo(0.1735, 1e-3));
    expect(tone(onDark, blue.b, 1), closeTo(0.9681, 1e-3));
    expect(tone(clear.wornAt(200, tint: blue), blue.b, 0), closeTo(0.6, 1e-3));
  });

  test('glass between a control and a panel wears part of the veil', () {
    final panel = recipeOf(
      (
        look: const Ios27RegularLook(brightness: Brightness.dark),
        side: 120,
        greyTint: false,
      ),
      (slider: 0, reduceTransparency: false),
    );
    expect(panel.bleed.opacity, closeTo(0.8 * 56 / 96, 1e-12));
  });
}
