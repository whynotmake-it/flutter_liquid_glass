import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';

import 'value_contract.dart';

bool _b(bool value) => bool.parse('$value');

void main() {
  test('every recipe group compares by every field', () {
    expectEveryField(
      (v) => BlurFillRecipe(
        radius: v[0],
        unit: v[4],
        lighten: v[1],
        darken: v[2],
        cover: v[3],
      ),
      [4, 0.1, 0.2, 0.3, 1.94],
      prints: false,
    );
    expectEveryField(
      (v) => FaceRecipe(
        black: v[0],
        white: v[1],
        saturation: v[2],
        fill: Color.from(alpha: v[3], red: 0, green: 0, blue: 0),
        maxLuma: v[4],
      ),
      [0.1, 0.2, 0.3, 0.4, 0.5],
      prints: false,
    );
    expectEveryField(
      (v) => BleedRecipe(
        opacity: v[0],
        black: v[1],
        white: v[2],
        saturation: v[3],
        onBright: v[4],
      ),
      [0.1, 0.2, 0.3, 0.4, 0.5],
      prints: false,
    );
    expectEveryField(
      (v) => DropShadowRecipe(
        radius: v[0],
        opacity: v[1],
        offset: v[2],
        color: Color.from(alpha: v[3], red: 0, green: 0, blue: 0),
      ),
      [8, 0.2, 4, 0.3],
      prints: false,
    );
    expectEveryField(
      (v) => RingShadowRecipe(
        opacity: v[0],
        offset: v[1],
        strokeWidth: v[2],
        blurRadius: v[3],
      ),
      [0.1, 1, 2, 3],
      prints: false,
    );
    expectEveryField(
      (v) => DarkSpecularRecipe(
        amount: v[0],
        width: v[1],
        outset: v[2],
        colorBias: v[3],
        spread: v[4],
      ),
      [0.4, 2, 1, 0.2, 0.3],
      prints: false,
    );
    expectEveryField(
      (v) => RimHighlightRecipe(
        width: v[0],
        diffuseWidth: v[1],
        diffuseAmount: v[2],
        diffuseSpread: v[3],
        spread: v[4],
        curvature: v[5],
        opacity: v[6],
        black: v[7],
        white: v[8],
        saturation: v[9],
      ),
      [1, 8, 0.15, 0.65, 0.5, 0.75, 0.6, 0.1, 0.2, 1.2],
      prints: false,
    );
  });

  test('shapes compare by kind, side and radii', () {
    expectEqualValues(
      LiquidRoundedSuperellipse(radius: n(12)),
      LiquidRoundedSuperellipse(radius: n(12)),
      [
        LiquidRoundedSuperellipse(radius: n(13)),
        LiquidRoundedSuperellipse.vertical(top: n(12), bottom: n(20)),
        LiquidRoundedSuperellipse(
          radius: n(12),
          side: const BorderSide(),
        ),
        LiquidRoundedRectangle(radius: n(12)),
      ],
      prints: false,
    );
    expectEqualValues(
      LiquidRoundedRectangle(radius: n(8)),
      LiquidRoundedRectangle(radius: n(8)),
      [
        LiquidRoundedRectangle(radius: n(9)),
        LiquidRoundedSuperellipse(radius: n(8)),
      ],
      prints: false,
    );
    expectEqualValues(
      LiquidOval(side: BorderSide(width: n(2))),
      LiquidOval(side: BorderSide(width: n(2))),
      [
        LiquidOval(side: BorderSide(width: n(3))),
        LiquidRoundedRectangle(
          radius: 0,
          side: BorderSide(width: n(2)),
        ),
      ],
      prints: false,
    );
  });

  test('appearances compare by tint, visibility and color model', () {
    expectEqualValues(
      GlassAppearance(
        colorModel: const GlassColorModel.direct(
          brightness: Brightness.light,
        ),
        tint: Color(0x40FF0000 + n(1).toInt()),
      ),
      GlassAppearance(
        colorModel: const GlassColorModel.direct(
          brightness: Brightness.light,
        ),
        tint: Color(0x40FF0000 + n(1).toInt()),
      ),
      [
        GlassAppearance(
          colorModel: const GlassColorModel.direct(
            brightness: Brightness.light,
          ),
          tint: Color(0x40FF0000 + n(2).toInt()),
        ),
        GlassAppearance(
          colorModel: const GlassColorModel.direct(
            brightness: Brightness.light,
          ),
          tint: Color(0x40FF0000 + n(1).toInt()),
          visibility: n(0.5),
        ),
        GlassAppearance(
          tint: Color(0x40FF0000 + n(1).toInt()),
          colorModel: const Ios27ClearLook(
            brightness: Brightness.light,
          ),
        ),
      ],
      prints: false,
    );
  });

  test('color models compare by parameters and adjustments', () {
    expectEqualValues(
      GlassColorModel.direct(
        brightness: Brightness.light,
        saturation: n(1.2),
      ),
      GlassColorModel.direct(
        brightness: Brightness.light,
        saturation: n(1.2),
      ),
      [
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.3),
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.2),
          transmissionGamma: n(2),
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.2),
          vibrancy: n(1),
        ),
        GlassColorModel.direct(
          saturation: n(1.2),
          brightness: Brightness.dark,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.2),
          glintStrength: 0,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.2),
          contourStrength: 0,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.2),
          contourDirectionality: 0,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: n(1.2),
          bevelShadowStrength: 0,
        ),
      ],
      prints: false,
    );
    expect(
      const GlassColorModel.direct(brightness: Brightness.light),
      const GlassColorModel.direct(
        brightness: Brightness.light,
        glintStrength: 0.6,
        contourStrength: 0.43,
        contourDirectionality: 0.77,
        bevelShadowStrength: 0.036,
      ),
    );
    expectEqualValues(
      Ios27RegularLook(brightness: _dark()),
      Ios27RegularLook(brightness: _dark()),
      [
        const Ios27RegularLook(brightness: Brightness.light),
        const Ios27RegularLook(
          brightness: Brightness.dark,
          highContrast: true,
        ),
        const Ios27ClearLook(brightness: Brightness.light),
        const GlassColorModel.direct(brightness: Brightness.light),
      ],
      prints: false,
    );
    expectEqualValues(
      Ios27ClearLook(
        brightness: Brightness.light,
        highContrast: _b(true),
      ),
      const Ios27ClearLook(
        brightness: Brightness.light,
        highContrast: true,
      ),
      [
        const Ios27ClearLook(brightness: Brightness.light),
        const Ios27RegularLook(
          brightness: Brightness.light,
          highContrast: true,
        ),
      ],
      prints: false,
    );
    expectEqualValues(
      Ios27LensLook(brightness: _dark()),
      const Ios27LensLook(brightness: Brightness.dark),
      [
        const Ios27LensLook(brightness: Brightness.light),
        const Ios27LensLook.small(brightness: Brightness.dark),
        const Ios27RegularLook(brightness: Brightness.dark),
      ],
      prints: false,
    );
    expectEqualValues(
      Ios27LoupeLook(brightness: _dark()),
      const Ios27LoupeLook(brightness: Brightness.dark),
      [
        const Ios27LoupeLook(brightness: Brightness.light),
        const Ios27LensLook(brightness: Brightness.dark),
        const Ios27ClearLook(brightness: Brightness.dark),
      ],
      prints: false,
    );
  });

  test('a color model is the direct one or a look, each kind with its own '
      'fields', () {
    String kind(GlassColorModel model) => switch (model) {
      GlassDirectColorModel(:final saturation) => 'direct $saturation',
      Ios27RegularLook(:final brightness) => 'regular ${brightness.name}',
      Ios27ClearLook() => 'clear',
      Ios27LensLook(:final small) => small ? 'small lens' : 'lens',
      Ios27LoupeLook() => 'loupe',
      GlassLook() => throw StateError('$model is no look of iOS 27'),
    };
    expect(
      kind(
        const GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: 2,
        ),
      ),
      'direct 2.0',
    );
    expect(
      kind(
        const Ios27RegularLook(brightness: Brightness.dark),
      ),
      'regular dark',
    );
    expect(
      kind(
        const Ios27ClearLook(brightness: Brightness.light),
      ),
      'clear',
    );
    expect(
      kind(const Ios27LensLook(brightness: Brightness.light)),
      'lens',
    );
    expect(
      kind(const Ios27LoupeLook(brightness: Brightness.light)),
      'loupe',
    );
    expect(
      kind(
        const Ios27LensLook.small(
          brightness: Brightness.light,
        ),
      ),
      'small lens',
    );
  });

  test('every appearance constructor defaults to one tint', () {
    const none = Color(0x00000000);
    expect(
      const GlassAppearance(
        colorModel: GlassColorModel.direct(brightness: Brightness.light),
      ).tint,
      none,
    );
    expect(
      const GlassAppearance(
        colorModel: Ios27ClearLook(
          brightness: Brightness.light,
        ),
      ).tint,
      none,
    );
    expect(
      const GlassAppearance(
        colorModel: Ios27RegularLook(
          brightness: Brightness.light,
        ),
      ).tint,
      none,
    );
  });

  test('shapes of one kind lerp into each other', () {
    const from = LiquidRoundedSuperellipse(radius: 10);
    const to = LiquidRoundedSuperellipse.vertical(top: 20, bottom: 40);
    const middle = LiquidRoundedSuperellipse.vertical(top: 15, bottom: 25);
    expect(ShapeBorder.lerp(from, to, 0.5), middle);
    expect(from.lerpTo(to, 0.5), middle);
    expect(to.lerpFrom(from, 0.5), middle);
    expect(
      ShapeBorder.lerp(
        const LiquidRoundedRectangle(radius: 4),
        const LiquidRoundedRectangle(radius: 8),
        0.25,
      ),
      const LiquidRoundedRectangle(radius: 5),
    );
    expect(
      ShapeBorder.lerp(const LiquidOval(), const LiquidOval(), 0.5),
      const LiquidOval(),
    );
    expect(const LiquidOval().copyWith(), isA<LiquidOval>());
    expect(
      const LiquidRoundedSuperellipse(radius: 12).borderRadius,
      BorderRadius.circular(12),
    );
  });

  test('silhouettes compare by their shape and bounds, or by their path', () {
    const shape = LiquidRoundedSuperellipse(radius: 12);
    const bounds = Rect.fromLTWH(0, 0, 40, 20);
    expectEqualValues(
      LiquidGlassSilhouette.shape(shape, Rect.fromLTWH(0, 0, n(40), 20)),
      LiquidGlassSilhouette.shape(shape, Rect.fromLTWH(0, 0, n(40), 20)),
      [
        const LiquidGlassSilhouette.shape(LiquidOval(), bounds),
        LiquidGlassSilhouette.shape(shape, bounds.shift(const Offset(1, 0))),
        LiquidGlassSilhouette.path(Path()..addRect(bounds)),
      ],
      prints: false,
    );
    final path = Path()..addRect(bounds);
    expect(LiquidGlassSilhouette.path(path), LiquidGlassSilhouette.path(path));
    expect(LiquidGlassSilhouette.path(path).bounds, bounds);
    expect(
      LiquidGlassSilhouette.path(path),
      isNot(LiquidGlassSilhouette.path(Path()..addRect(bounds))),
    );
  });

  test('worn models compare by their recipe and numbers', () {
    expectEqualValues(
      WornColorModel.recipe((
        look: const Ios27RegularLook(brightness: Brightness.light),
        side: n(100),
        greyTint: false,
      )),
      WornColorModel.recipe((
        look: const Ios27RegularLook(brightness: Brightness.light),
        side: n(100),
        greyTint: false,
      )),
      [
        WornColorModel.recipe((
          look: const Ios27RegularLook(brightness: Brightness.light),
          side: n(101),
          greyTint: false,
        )),
        WornColorModel.recipe((
          look: const Ios27RegularLook(brightness: Brightness.light),
          side: n(100),
          greyTint: true,
        )),
        WornColorModel.recipe((
          look: const Ios27RegularLook(
            brightness: Brightness.light,
            highContrast: true,
          ),
          side: n(100),
          greyTint: false,
        )),
        WornColorModel.recipe((
          look: const Ios27LensLook(
            brightness: Brightness.light,
          ) as GlassLook,
          side: n(100),
          greyTint: false,
        )),
        WornColorModel.direct(
          blursAs: const Ios27RegularLook(
            brightness: Brightness.light,
          ),
          saturation: n(1),
        ),
        const WornColorModel.direct(
          blursAs: Ios27RegularLook(brightness: Brightness.dark),
        ),
        const WornColorModel.direct(
          blursAs: Ios27RegularLook(brightness: Brightness.light),
          rim: DirectRim(
            glintStrength: 0.6,
            contourStrength: 0,
            contourDirectionality: 0,
            bevelShadowStrength: 0,
          ),
        ),
      ],
      prints: false,
    );
  });

  test('glass optics compare by every field', () {
    final optics = GlassOptics(refractionHeight: n(20));
    expectEqualValues(optics, GlassOptics(refractionHeight: n(20)), [
      optics.copyWith(refractionHeight: n(21)),
      optics.copyWith(refractionAmount: n(optics.refractionAmount + 1)),
      optics.copyWith(refractionFitsShape: !optics.refractionFitsShape),
      optics.copyWith(lens: LiquidGlassLens(shrink: n(0.1))),
      optics.copyWith(sliderPosition: n(0.5)),
      optics.copyWith(blur: n(9)),
      optics.copyWith(reduceTransparency: !optics.reduceTransparency),
    ], prints: false);
    expect(optics.copyWith(), optics);
  });
}

Brightness _dark() => Brightness.values[Brightness.dark.index];
