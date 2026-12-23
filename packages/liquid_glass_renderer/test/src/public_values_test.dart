import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

import 'shared.dart';
import 'value_contract.dart';

void main() {
  test('custom settings compare and print by every field', () {
    LiquidGlassCustomSettings make({
      LiquidGlassColorModel? colorModel,
      double height = 20,
      double amount = 60,
      LiquidGlassLens lens = const LiquidGlassLens(pull: 4),
      double? blur = 3,
      List<LiquidGlassShadow>? shadows,
    }) => LiquidGlassSettings.custom(
      colorModel: colorModel ?? const LiquidGlassColorModel.direct(),
      refractionHeight: n(height),
      refractionAmount: n(amount),
      lens: lens,
      blur: blur == null ? null : n(blur),
      shadows: shadows ?? [LiquidGlassShadow(blurRadius: n(4))],
    ) as LiquidGlassCustomSettings;
    final base = make();
    expectValue(make, [
      make(colorModel: const LiquidGlassColorModel.direct(saturation: 2)),
      make(height: 21),
      make(amount: 61),
      make(lens: const LiquidGlassLens(pull: 5)),
      make(blur: 4),
      make(blur: null),
      make(shadows: const []),
      base.copyWith(refractionFitsShape: false),
    ]);
    expect(base.copyWith(), base);
  });

  test('iOS 27 settings compare by kind and value', () {
    expectValue(() => LiquidGlassSettings.ios27SwitchThumb(lift: n(0.5)), [
      LiquidGlassSettings.ios27SwitchThumb(lift: n(0.25)),
      LiquidGlassSettings.ios27Lens(lift: n(0.5)),
      LiquidGlassSettings.ios27SliderThumb(lift: n(0.5)),
      LiquidGlassSettings.ios27Loupe(open: n(0.5)),
    ]);
    expectValue(() => LiquidGlassSettings.ios27Loupe(open: n(1)), [
      LiquidGlassSettings.ios27Loupe(open: n(0.75)),
      LiquidGlassSettings.ios27Lens(lift: n(1)),
    ]);
    expectValue(
      () => LiquidGlassSettings.ios27Regular(castsShadow: bool.parse('true')),
      [
        const LiquidGlassSettings.ios27Regular(castsShadow: false),
        const LiquidGlassSettings.ios27Clear(),
      ],
    );
  });

  test('color models compare and print by every field', () {
    LiquidGlassColorModel direct(List<double> v) =>
        LiquidGlassColorModel.direct(
          saturation: v[0],
          transmissionGamma: v[1],
          vibrancy: v[2],
          glintStrength: v[3],
          contourStrength: v[4],
          contourDirectionality: v[5],
          bevelShadowStrength: v[6],
        );
    const values = [1.5, 0.9, 0.2, 0.6, 0.3, 0.4, 0.1];
    expectEveryField(
      direct,
      values,
      others: [
        const LiquidGlassColorModel.direct(),
        const LiquidGlassColorModel.ios27Regular(),
      ],
    );
    final kinds = [
      LiquidGlassColorModel.ios27Regular,
      LiquidGlassColorModel.ios27Clear,
      LiquidGlassColorModel.ios27Lens,
      LiquidGlassColorModel.ios27SmallLens,
    ];
    for (final kind in kinds) {
      expectValue(kind, [
        for (final other in kinds)
          if (other != kind) other(),
      ]);
    }
  });

  test('shadows and silhouettes compare and print by every field', () {
    LiquidGlassShadow shadow(List<double> v) => LiquidGlassShadow(
      color: Color.from(alpha: v[0], red: 0, green: 0, blue: 0),
      offset: Offset(v[1], v[2]),
      blurRadius: v[3],
      spreadRadius: v[4],
    );
    const values = [0.5, 1.0, 2.0, 8.0, 1.0];
    expectEveryField(shadow, values);
    expectValue(
      () => LiquidGlassSilhouette.shape(
        LiquidRoundedSuperellipse(radius: n(12)),
        Rect.fromLTWH(0, 0, n(40), 20),
      ),
      [
        const LiquidGlassSilhouette.shape(
          LiquidRoundedSuperellipse(radius: 13),
          Rect.fromLTWH(0, 0, 40, 20),
        ),
        const LiquidGlassSilhouette.shape(
          LiquidRoundedSuperellipse(radius: 12),
          Rect.fromLTWH(0, 0, 41, 20),
        ),
        const LiquidGlassSilhouette.shape(
          LiquidOval(),
          Rect.fromLTWH(0, 0, 40, 20),
        ),
      ],
    );
    final path = Path()..addOval(const Rect.fromLTWH(0, 0, 10, 10));
    expectValue(
      () => LiquidGlassSilhouette.path(path),
      const [],
      unprinted: [LiquidGlassSilhouette.path(Path())],
    );
  });

  test('filter effects and frost bands compare and print by every field', () {
    expectValue(
      () => LiquidGlassFilterEffect.frost(
        sigma: n(6),
        colorMatrix: [for (var i = 0; i < 20; i++) n(i / 20)],
      ),
      [
        LiquidGlassFilterEffect.frost(sigma: n(7)),
        LiquidGlassFilterEffect.frost(
          sigma: n(6),
          colorMatrix: [for (var i = 0; i < 20; i++) n(i / 10)],
        ),
      ],
    );
    expectValue(
      () => LiquidGlassFilterEffect.image(
        ui.ImageFilter.blur(sigmaX: n(2), sigmaY: n(2)),
        reach: n(6),
      ),
      [
        LiquidGlassFilterEffect.image(
          ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          reach: 6,
        ),
        LiquidGlassFilterEffect.image(
          ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          reach: 7,
        ),
      ],
    );
    LiquidGlassFrostBand hard(List<double> v, {AxisDirection? edge}) =>
        LiquidGlassFrostBand.hard(
          sigma: v[0],
          edge: edge ?? AxisDirection.up,
          fadeColor: Color.from(alpha: v[1], red: 1, green: 1, blue: 1),
          lineColor: Color.from(alpha: v[2], red: 0, green: 0, blue: 0),
          saturation: v[3],
          lighten: v[4],
          frostStart: v[5],
          frostFloor: v[6],
          presence: v[7],
        );
    const hardValues = [8.0, 0.5, 0.25, 1.2, 0.1, 0.25, 0.25, 0.75];
    expectEveryField(
      hard,
      hardValues,
      others: [
        hard(hardValues, edge: AxisDirection.down),
      ],
    );
    LiquidGlassFrostBand soft(List<double> v, {AxisDirection? edge}) =>
        LiquidGlassFrostBand.soft(
          sigma: v[0],
          edge: edge ?? AxisDirection.up,
          fadeColor: Color.from(alpha: v[1], red: 1, green: 1, blue: 1),
          fadeStart: v[2],
          fadeEnd: v[3],
          presence: v[4],
        );
    const softValues = [8.0, 0.5, 0.25, 0.75, 0.5];
    expectEveryField(
      soft,
      softValues,
      others: [
        soft(softValues, edge: AxisDirection.down),
      ],
    );
  });

  test('frames, fields, glows and backdrops compare and print by every '
      'field', () {
    final samples = Float32List(36);
    final edge = Path()..addRect(const Rect.fromLTWH(0, 0, 2, 2));
    LiquidGlassField field({
      Float32List? data,
      int columns = 2,
      double x = 0,
      double step = 1,
    }) => LiquidGlassField(
      samples: data ?? samples,
      columns: int.parse('$columns'),
      rows: 2,
      origin: Offset(n(x), 0),
      step: n(step),
      edge: edge,
    );
    expectValue(
      field,
      [field(columns: 3), field(x: 1), field(step: 2)],
      unprinted: [field(data: Float32List(36))],
    );
    expectValue(
      () => LiquidGlassLayerFrame(
        settings: LiquidGlassSettings.ios27SwitchThumb(lift: n(0.5)),
        field: field(),
        contentBlurSigma: n(2),
      ),
      [
        LiquidGlassLayerFrame(
          settings: const LiquidGlassSettings.ios27SwitchThumb(lift: 0.25),
          field: field(),
          contentBlurSigma: 2,
        ),
        const LiquidGlassLayerFrame(
          settings: LiquidGlassSettings.ios27SwitchThumb(lift: 0.5),
          contentBlurSigma: 2,
        ),
        LiquidGlassLayerFrame(
          settings: const LiquidGlassSettings.ios27SwitchThumb(lift: 0.5),
          field: field(),
          contentBlurSigma: 3,
        ),
      ],
    );
    LiquidGlassGlow glow(List<double> v) => LiquidGlassGlow(
      center: Offset(v[0], v[1]),
      sigma: v[2],
      gain: v[3],
      wash: v[4],
    );
    const glowValues = [10.0, 20.0, 12.0, 0.5, 0.25];
    expectEveryField(glow, glowValues);
    LiquidGlassShapeFrame shape(
      List<double> v, {
      LiquidGlassGlow? lit,
      bool oval = false,
    }) => LiquidGlassShapeFrame(
      shape: oval
          ? const LiquidOval()
          : LiquidRoundedSuperellipse(radius: v[0]),
      tint: Color.from(alpha: v[1], red: 1, green: 0, blue: 0),
      visibility: v[2],
      rect: Rect.fromLTWH(v[3], 0, 40, 20),
      scaleX: v[4],
      scaleY: v[5],
      restingSize: Size(v[6], 20),
      glow: lit,
    );
    const shapeValues = [12.0, 0.5, 0.75, 4.0, 1.0, 1.0, 40.0];
    expectEveryField(
      shape,
      shapeValues,
      others: [
        shape(shapeValues, lit: const LiquidGlassGlow()),
        shape(shapeValues, oval: true),
      ],
    );
    expectValue(
      () => LiquidGlassBackdrop.solid(
        Color.from(alpha: n(1), red: 1, green: 0, blue: 0),
      ),
      [
        const LiquidGlassBackdrop.solid(Color(0xFF00FF00)),
        const LiquidGlassBackdrop.read(),
      ],
    );
    expectValue(LiquidGlassBackdrop.read, const [
      LiquidGlassBackdrop.solid(Color(0xFF000000)),
    ]);
    expectValue(
      () => LiquidGlassContentBend(amount: n(2), depth: n(9)),
      const [
        LiquidGlassContentBend(amount: 3, depth: 9),
        LiquidGlassContentBend(amount: 2, depth: 10),
      ],
    );
  });

  test('a shader of the app compares and prints by program, reach, floats '
      'and images', () {
    final program = GlassShaderPrograms.cached(
      ShaderProgram.backdropFrost.key,
    )!;
    final other = GlassShaderPrograms.cached(ShaderProgram.copyLevels.key)!;
    expectValue(
      () => LiquidGlassFilterEffect.shader(
        program,
        reach: n(4),
        floats: [n(1), n(2)],
      ),
      [
        LiquidGlassFilterEffect.shader(program, reach: 5, floats: const [1, 2]),
        LiquidGlassFilterEffect.shader(program, reach: 4, floats: const [1, 3]),
      ],
      unprinted: [
        LiquidGlassFilterEffect.shader(other, reach: 4, floats: const [1, 2]),
      ],
    );
  }, skip: skipProperGlassTests);

  testWidgets('a place is equal where glass draws at the same place', (
    tester,
  ) async {
    final places = <LiquidGlassPlace?>[];
    Widget reader() => Builder(
      builder: (context) {
        places.add(LiquidGlassPlace.maybeOf(context));
        return const SizedBox(width: 20, height: 20);
      },
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            LiquidGlassLayer(
              child: Row(children: [reader(), reader()]),
            ),
            LiquidGlassLayer(
              child: reader(),
            ),
          ],
        ),
      ),
    );
    final [a!, b!, c!] = places;
    expect(identical(a, b), isFalse);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(c));
  });

  test("an underlay's effects compare and print by every field", () {
    LiquidGlassUnderlayEffects make({
      double x = 4,
      double radius = 6,
      int alpha = 128,
      double sigma = 3,
    }) => LiquidGlassUnderlayEffects(
      transform: Matrix4.translationValues(n(x), 0, 0),
      clip: RRect.fromLTRBR(0, 0, 40, 20, Radius.circular(n(radius))),
      alpha: int.parse('$alpha'),
      blurSigma: n(sigma),
    );
    expectValue(make, [
      make(x: 5),
      make(radius: 7),
      make(alpha: 64),
      make(sigma: 4),
    ]);
  });
}
