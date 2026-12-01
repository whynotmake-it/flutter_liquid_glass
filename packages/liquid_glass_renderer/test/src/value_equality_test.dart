import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';

// Values built at run time, so that const canonicalisation cannot make two
// of them identical.
double _n(double value) => double.parse('$value');
bool _b(bool value) => bool.parse('$value');

void _holdsValue(Object a, Object same, List<Object> different) {
  expect(identical(a, same), isFalse);
  expect(a, same);
  expect(a.hashCode, same.hashCode);
  for (final other in different) {
    expect(a, isNot(other));
  }
}

// [make] of [values] against [make] of the same values built again and of
// each value in turn moved: a group compares by every field it has.
void _holdsEveryField(Object Function(List<double>) make, List<double> values) {
  _holdsValue(make([...values.map(_n)]), make([...values.map(_n)]), [
    for (var i = 0; i < values.length; i++)
      make([
        for (var j = 0; j < values.length; j++)
          _n(values[j] + (j == i ? 0.125 : 0)),
      ]),
  ]);
}

void main() {
  test('every recipe group compares by every field', () {
    _holdsEveryField(
      (v) => BlurFillRecipe(
        radius: v[0],
        lighten: v[1],
        darken: v[2],
        cover: v[3],
      ),
      [4, 0.1, 0.2, 0.3],
    );
    _holdsEveryField(
      (v) => FaceRecipe(
        black: v[0],
        white: v[1],
        saturation: v[2],
        fill: Color.from(alpha: v[3], red: 0, green: 0, blue: 0),
        maxLuma: v[4],
      ),
      [0.1, 0.2, 0.3, 0.4, 0.5],
    );
    _holdsEveryField(
      (v) => BleedRecipe(
        opacity: v[0],
        black: v[1],
        white: v[2],
        saturation: v[3],
        onBright: v[4],
      ),
      [0.1, 0.2, 0.3, 0.4, 0.5],
    );
    _holdsEveryField(
      (v) => DropShadowRecipe(
        radius: v[0],
        opacity: v[1],
        offset: v[2],
        color: Color.from(alpha: v[3], red: 0, green: 0, blue: 0),
      ),
      [8, 0.2, 4, 0.3],
    );
    _holdsEveryField(
      (v) => RingShadowRecipe(
        opacity: v[0],
        offset: v[1],
        strokeWidth: v[2],
        blurRadius: v[3],
      ),
      [0.1, 1, 2, 3],
    );
    _holdsEveryField(
      (v) => DarkSpecularRecipe(
        amount: v[0],
        width: v[1],
        outset: v[2],
        colorBias: v[3],
        spread: v[4],
      ),
      [0.4, 2, 1, 0.2, 0.3],
    );
    _holdsEveryField(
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
    );
  });

  test('shapes compare by kind, side and radii', () {
    _holdsValue(
      LiquidRoundedSuperellipse(radius: _n(12)),
      LiquidRoundedSuperellipse(radius: _n(12)),
      [
        LiquidRoundedSuperellipse(radius: _n(13)),
        LiquidRoundedSuperellipse.vertical(top: _n(12), bottom: _n(20)),
        LiquidRoundedSuperellipse(
          radius: _n(12),
          side: const BorderSide(),
        ),
        LiquidRoundedRectangle(radius: _n(12)),
      ],
    );
    _holdsValue(
      LiquidRoundedRectangle(radius: _n(8)),
      LiquidRoundedRectangle(radius: _n(8)),
      [
        LiquidRoundedRectangle(radius: _n(9)),
        LiquidRoundedSuperellipse(radius: _n(8)),
      ],
    );
    _holdsValue(
      LiquidOval(side: BorderSide(width: _n(2))),
      LiquidOval(side: BorderSide(width: _n(2))),
      [
        LiquidOval(side: BorderSide(width: _n(3))),
        LiquidRoundedRectangle(
          radius: 0,
          side: BorderSide(width: _n(2)),
        ),
      ],
    );
  });

  test('appearances compare by tint, visibility and color model', () {
    _holdsValue(
      GlassAppearance(
        colorModel: const GlassColorModel.direct(
          brightness: Brightness.light,
        ),
        tint: Color(0x40FF0000 + _n(1).toInt()),
      ),
      GlassAppearance(
        colorModel: const GlassColorModel.direct(
          brightness: Brightness.light,
        ),
        tint: Color(0x40FF0000 + _n(1).toInt()),
      ),
      [
        GlassAppearance(
          colorModel: const GlassColorModel.direct(
            brightness: Brightness.light,
          ),
          tint: Color(0x40FF0000 + _n(2).toInt()),
        ),
        GlassAppearance(
          colorModel: const GlassColorModel.direct(
            brightness: Brightness.light,
          ),
          tint: Color(0x40FF0000 + _n(1).toInt()),
          visibility: _n(0.5),
        ),
        GlassAppearance(
          tint: Color(0x40FF0000 + _n(1).toInt()),
          colorModel: const GlassColorModel.ios27Clear(
            brightness: Brightness.light,
          ),
        ),
      ],
    );
  });

  test('color models compare by parameters and adjustments', () {
    _holdsValue(
      GlassColorModel.direct(
        brightness: Brightness.light,
        saturation: _n(1.2),
      ),
      GlassColorModel.direct(
        brightness: Brightness.light,
        saturation: _n(1.2),
      ),
      [
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.3),
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.2),
          transmissionGamma: _n(2),
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.2),
          vibrancy: _n(1),
        ),
        GlassColorModel.direct(
          saturation: _n(1.2),
          brightness: Brightness.dark,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.2),
          glintStrength: 0,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.2),
          contourStrength: 0,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.2),
          contourDirectionality: 0,
        ),
        GlassColorModel.direct(
          brightness: Brightness.light,
          saturation: _n(1.2),
          bevelShadowStrength: 0,
        ),
      ],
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
    _holdsValue(
      GlassColorModel.ios27Regular(brightness: _dark()),
      GlassColorModel.ios27Regular(brightness: _dark()),
      [
        const GlassColorModel.ios27Regular(brightness: Brightness.light),
        const GlassColorModel.ios27Regular(
          brightness: Brightness.dark,
          highContrast: true,
        ),
        const GlassColorModel.ios27Clear(brightness: Brightness.light),
        const GlassColorModel.direct(brightness: Brightness.light),
      ],
    );
    _holdsValue(
      GlassColorModel.ios27Clear(
        brightness: Brightness.light,
        highContrast: _b(true),
      ),
      const GlassColorModel.ios27Clear(
        brightness: Brightness.light,
        highContrast: true,
      ),
      [
        const GlassColorModel.ios27Clear(brightness: Brightness.light),
        const GlassColorModel.ios27Regular(
          brightness: Brightness.light,
          highContrast: true,
        ),
      ],
    );
    _holdsValue(
      GlassColorModel.ios27Lens(brightness: _dark()),
      const GlassColorModel.ios27Lens(brightness: Brightness.dark),
      [
        const GlassColorModel.ios27Lens(brightness: Brightness.light),
        const GlassColorModel.ios27SmallLens(brightness: Brightness.dark),
        const GlassColorModel.ios27Regular(brightness: Brightness.dark),
      ],
    );
  });

  test('a color model is one of four kinds, each with its own fields', () {
    String kind(GlassColorModel model) => switch (model) {
      GlassDirectColorModel(:final saturation) => 'direct $saturation',
      GlassIos27RegularColorModel(:final brightness) =>
        'regular ${brightness.name}',
      GlassIos27ClearColorModel() => 'clear',
      GlassIos27LensColorModel(:final small) => small ? 'small lens' : 'lens',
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
        const GlassColorModel.ios27Regular(brightness: Brightness.dark),
      ),
      'regular dark',
    );
    expect(
      kind(
        const GlassColorModel.ios27Clear(brightness: Brightness.light),
      ),
      'clear',
    );
    expect(
      kind(const GlassColorModel.ios27Lens(brightness: Brightness.light)),
      'lens',
    );
    expect(
      kind(
        const GlassColorModel.ios27SmallLens(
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
      const GlassAppearance.ios27Clear(brightness: Brightness.light).tint,
      none,
    );
    expect(
      const GlassAppearance.ios27Regular(
        brightness: Brightness.light,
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
    _holdsValue(
      LiquidGlassSilhouette.shape(shape, Rect.fromLTWH(0, 0, _n(40), 20)),
      LiquidGlassSilhouette.shape(shape, Rect.fromLTWH(0, 0, _n(40), 20)),
      [
        const LiquidGlassSilhouette.shape(LiquidOval(), bounds),
        LiquidGlassSilhouette.shape(shape, bounds.shift(const Offset(1, 0))),
        LiquidGlassSilhouette.path(Path()..addRect(bounds)),
      ],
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
    _holdsValue(
      WornColorModel.recipe((
        variant: GlassVariant.regular,
        brightness: Brightness.light,
        shortSide: _n(100),
        greyTint: false,
        highContrast: false,
        lift: GlassLift.resting,
      )),
      WornColorModel.recipe((
        variant: GlassVariant.regular,
        brightness: Brightness.light,
        shortSide: _n(100),
        greyTint: false,
        highContrast: false,
        lift: GlassLift.resting,
      )),
      [
        WornColorModel.recipe((
          variant: GlassVariant.regular,
          brightness: Brightness.light,
          shortSide: _n(101),
          greyTint: false,
          highContrast: false,
          lift: GlassLift.resting,
        )),
        WornColorModel.recipe((
          variant: GlassVariant.regular,
          brightness: Brightness.light,
          shortSide: _n(100),
          greyTint: true,
          highContrast: false,
          lift: GlassLift.resting,
        )),
        WornColorModel.recipe((
          variant: GlassVariant.regular,
          brightness: Brightness.light,
          shortSide: _n(100),
          greyTint: false,
          highContrast: true,
          lift: GlassLift.resting,
        )),
        WornColorModel.recipe((
          variant: GlassVariant.regular,
          brightness: Brightness.light,
          shortSide: _n(100),
          greyTint: false,
          highContrast: false,
          lift: GlassLift.lens,
        )),
        WornColorModel.direct(brightness: Brightness.light, saturation: _n(1)),
        const WornColorModel.direct(brightness: Brightness.dark),
        const WornColorModel.direct(
          brightness: Brightness.light,
          rim: DirectRim(
            glintStrength: 0.6,
            contourStrength: 0,
            contourDirectionality: 0,
            bevelShadowStrength: 0,
          ),
        ),
      ],
    );
  });

  test('settings compare by every field', () {
    final settings = GlassOptics(refractionHeight: _n(20));
    _holdsValue(settings, GlassOptics(refractionHeight: _n(20)), [
      GlassOptics(refractionHeight: _n(21)),
      settings.copyWith(blur: _n(9)),
      settings.copyWith(sliderPosition: _n(0.5)),
      settings.copyWith(refractionFitsShape: false),
    ]);
    expect(settings.copyWith(), settings);
  });
}

Brightness _dark() => Brightness.values[Brightness.dark.index];
