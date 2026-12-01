import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/resolved_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/render_liquid_glass_geometry.dart';

import 'shared.dart';

const _light = LiquidGlassThemeData(
  brightness: Brightness.light,
  highContrast: false,
  sliderPosition: 0.5,
);

const _darkContrast = LiquidGlassThemeData(
  brightness: Brightness.dark,
  highContrast: true,
  reduceTransparency: true,
);

const _tint = Color(0x330A84FF);

List<ShapeGeometry> _drawn(WidgetTester tester) => [
  for (final drawn
      in tester.allRenderObjects
          .whereType<LiquidGlassRenderObject>()
          .toSet()
          .single
          .frameShapes
          .drawn)
    drawn.shape,
];

void main() {
  group('an iOS 27 kind under a theme', () {
    test('regular glass draws the optics, face and shadow of iOS 27 regular '
        'glass under the theme', () {
      for (final theme in [_light, _darkContrast]) {
        final brightness = theme.brightness!;
        final glass = resolveGlass(
          const LiquidGlassSettings.ios27Regular(),
          theme,
        );
        expect(
          glass.optics,
          GlassOptics.ios27Regular(
            sliderPosition: theme.sliderPosition,
            reduceTransparency: theme.reduceTransparency,
          ),
        );
        expect(
          glass.appearance,
          GlassAppearance.ios27Regular(
            brightness: brightness,
            highContrast: theme.highContrast!,
          ),
        );
        expect(glass.shadows, [
          ShapeShadow.ios27Regular(brightness: brightness),
        ]);
        expect(glass.lens, isNull);
      }
    });

    test('regular glass that casts no shadow casts none', () {
      final glass = resolveGlass(
        const LiquidGlassSettings.ios27Regular(castsShadow: false),
        _light,
      );
      expect(glass.shadows, isEmpty);
    });

    test('clear glass draws the clear optics and face, and casts no '
        'shadow', () {
      for (final theme in [_light, _darkContrast]) {
        final glass = resolveGlass(
          const LiquidGlassSettings.ios27Clear(),
          theme,
        );
        expect(
          glass.optics,
          GlassOptics.ios27Clear(
            sliderPosition: theme.sliderPosition,
            reduceTransparency: theme.reduceTransparency,
          ),
        );
        expect(
          glass.appearance,
          GlassAppearance.ios27Clear(
            brightness: theme.brightness!,
            highContrast: theme.highContrast!,
          ),
        );
        expect(glass.shadows, isEmpty);
      }
    });
  });

  test('custom glass carries its optics, wears its face in the theme and '
      'casts its shadows as given', () {
    const shadow = LiquidGlassShadow(
      color: Color(0x24000000),
      offset: Offset(0, 6),
      blurRadius: 20,
    );
    final glass = resolveGlass(
      const LiquidGlassSettings.custom(
        colorModel: LiquidGlassColorModel.direct(contourStrength: 0.08),
        refractionHeight: 8,
        refractionAmount: 34.5,
        refractionFitsShape: false,
        lens: LiquidGlassLens(dispersion: -0.06),
        blur: 0,
        shadows: [shadow],
      ),
      _darkContrast,
    );
    expect(
      glass.optics,
      const GlassOptics(
        refractionHeight: 8,
        refractionAmount: 34.5,
        refractionFitsShape: false,
        lens: LiquidGlassLens(dispersion: -0.06),
        blur: 0,
        reduceTransparency: true,
      ),
    );
    expect(
      glass.appearance.colorModel,
      const GlassColorModel.direct(
        brightness: Brightness.dark,
        contourStrength: 0.08,
      ),
    );
    expect(glass.shadows, [shapeShadowOf(shadow)]);
  });

  group('a lifted lens', () {
    // The lens on iOS 27.2.
    test('a selection bends, pulls and parts colors by its short side', () {
      final glass = resolveGlass(
        const LiquidGlassSettings.ios27Lens(lift: 1),
        _light,
      );
      final optics = glass.lens!.opticsAt(70);
      expect(optics.lens.shrink, 0);
      expect(optics.lens.pull, 9);
      expect(optics.lens.pullDepth, 36);
      expect(optics.lens.dispersion, 0);
      expect(optics.blur, 0);
      expect(optics.refractionAmount, moreOrLessEquals(10.5));
      expect(optics.refractionHeight, moreOrLessEquals(7));
      expect(optics.lens.aberration, moreOrLessEquals(3.684, epsilon: 1e-3));
      expect(optics.lens.aberrationDepth, moreOrLessEquals(14));
      expect(
        glass.appearance.colorModel,
        const GlassColorModel.ios27Lens(brightness: Brightness.light),
      );
      expect(glass.shadows, isEmpty);
    });

    test('a knob bends by its own law and parts no colors', () {
      final glass = resolveGlass(
        const LiquidGlassSettings.ios27Knob(lift: 1),
        _light,
      );
      final optics = glass.lens!.opticsAt(38.33);
      expect(optics.lens.pull, 9);
      expect(optics.refractionAmount, moreOrLessEquals(11.5, epsilon: 1e-2));
      expect(optics.refractionHeight, moreOrLessEquals(6.9, epsilon: 1e-2));
      expect(optics.lens.aberration, 0);
      expect(optics.blur, 0);
      expect(
        glass.appearance.colorModel,
        const GlassColorModel.ios27SmallLens(brightness: Brightness.light),
      );
    });

    test('a thumb pulls nothing, and with no short side yet keeps the bevel '
        'of the glass it rests as', () {
      final law = resolveGlass(
        const LiquidGlassSettings.ios27Thumb(lift: 1),
        _light,
      ).lens!;
      final optics = law.opticsAt(null);
      expect(optics.lens.pull, 0);
      expect(optics.refractionAmount, 0);
      expect(optics.lens.aberration, 0);
      expect(optics.refractionHeight, law.resting.refractionHeight);
    });

    test('the content over a lens parts as its glass does', () {
      expect(lensParting(70).amount, moreOrLessEquals(3.684, epsilon: 1e-3));
      expect(
        lensParting(70, lift: 0.5).amount,
        moreOrLessEquals(1.842, epsilon: 1e-3),
      );
      expect(lensParting(70, lift: 0).amount, 0);
      expect(lensParting(70).depth, 14);
    });

    testWidgets('a live lens wears its optics at the short side its shape '
        'draws at, and writes its lift without a build', (tester) async {
      final frame = ValueNotifier(
        const LiquidGlassLayerFrame(
          settings: LiquidGlassSettings.ios27Lens(lift: 0.5),
        ),
      );
      addTearDown(frame.dispose);
      var builds = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: LiquidGlassLayer.live(
              frame: frame,
              child: LiquidGlass(
                shape: const LiquidRoundedSuperellipse(radius: 35),
                child: Builder(
                  builder: (context) {
                    builds++;
                    return const SizedBox(width: 114, height: 70);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      LiquidGlassRenderObject layer() => tester.allRenderObjects
          .whereType<LiquidGlassRenderObject>()
          .toSet()
          .single;
      expect(layer().settings.refractionAmount, moreOrLessEquals(5.25));
      final built = builds;

      frame.value = const LiquidGlassLayerFrame(
        settings: LiquidGlassSettings.ios27Lens(lift: 1),
      );
      await tester.pump();
      expect(layer().settings.refractionAmount, moreOrLessEquals(10.5));
      expect(
        layer().settings.lens.aberration,
        moreOrLessEquals(3.684, epsilon: 1e-3),
      );
      expect(builds, built);
    }, skip: skipProperGlassTests);
  });

  test('the fallback draws fake glass only where its policy says, and '
      'always where full glass cannot draw', () {
    const capable = LiquidGlassSupport.available(
      deviceClass: LiquidGlassDeviceClass.capable,
    );
    const gles = LiquidGlassSupport.available(
      deviceClass: LiquidGlassDeviceClass.gles,
    );
    const pending = LiquidGlassSupport.pending();
    const unavailable = LiquidGlassSupport.unavailable('Skia');
    expect(LiquidGlassFallback.whereWeak.drawsFullGlass(capable), isTrue);
    expect(LiquidGlassFallback.whereWeak.drawsFullGlass(gles), isFalse);
    expect(LiquidGlassFallback.whereUnavailable.drawsFullGlass(gles), isTrue);
    expect(LiquidGlassFallback.always.drawsFullGlass(capable), isFalse);
    for (final fallback in LiquidGlassFallback.values) {
      expect(fallback.drawsFullGlass(pending), isFalse, reason: '$fallback');
      expect(
        fallback.drawsFullGlass(unavailable),
        isFalse,
        reason: '$fallback',
      );
    }
  });

  group('the theme', () {
    testWidgets('lays its values over the theme above, and takes the '
        'appearance and contrast from MediaQuery where none gives them', (
      tester,
    ) async {
      late LiquidGlassThemeData inner;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            platformBrightness: Brightness.dark,
            highContrast: true,
          ),
          child: LiquidGlassTheme(
            sliderPosition: 0.7,
            reduceTransparency: true,
            child: LiquidGlassTheme(
              fallback: LiquidGlassFallback.always,
              child: Builder(
                builder: (context) {
                  inner = LiquidGlassTheme.of(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(
        inner,
        const LiquidGlassThemeData(
          brightness: Brightness.dark,
          highContrast: true,
          sliderPosition: 0.7,
          reduceTransparency: true,
          fallback: LiquidGlassFallback.always,
        ),
      );
    });

    testWidgets('a shape on regular glass casts the shadow of its theme and '
        'wears its face in its own tint, and one on clear glass casts none', (
      tester,
    ) async {
      Future<ShapeGeometry> shape(LiquidGlassSettings settings) async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: LiquidGlassTheme(
              brightness: Brightness.dark,
              child: Center(
                child: LiquidGlassLayer(
                  settings: settings,
                  child: const LiquidGlass(
                    shape: LiquidOval(),
                    tint: _tint,
                    child: SizedBox.square(dimension: 44),
                  ),
                ),
              ),
            ),
          ),
        );
        return _drawn(tester).single;
      }

      final regular = await shape(const LiquidGlassSettings.ios27Regular());
      expect(
        regular.shadows,
        castGlassShadows(const [
          ShapeShadow.ios27Regular(brightness: Brightness.dark),
        ], const Size.square(44)),
      );
      expect(
        regular.appearance,
        const GlassAppearance(
          tint: _tint,
          colorModel: GlassColorModel.ios27Regular(
            brightness: Brightness.dark,
          ),
        ).wear(const Size.square(44)),
      );
      final clear = await shape(const LiquidGlassSettings.ios27Clear());
      expect(clear.shadows, isEmpty);
    });

    testWidgets("a shape in the child of another casts its layer's shadow "
        'on the layer of its own it draws on', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: LiquidGlassLayer(
              child: LiquidGlass(
                shape: LiquidRoundedSuperellipse(radius: 30),
                child: SizedBox(
                  width: 200,
                  height: 120,
                  child: Center(
                    child: LiquidGlass(
                      shape: LiquidOval(),
                      child: SizedBox.square(dimension: 44),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final shapes = [
        for (final layer
            in tester.allRenderObjects
                .whereType<LiquidGlassRenderObject>()
                .toSet())
          for (final drawn in layer.frameShapes.drawn) drawn.shape,
      ];
      expect(shapes, hasLength(2));
      expect(shapes.map((shape) => shape.shadows), everyElement(isNotEmpty));
    });

    testWidgets('a live frame of another kind, written while a shape '
        'builds, reaches every shape in that frame', (tester) async {
      final frame = ValueNotifier(
        const LiquidGlassLayerFrame(
          settings: LiquidGlassSettings.ios27Regular(),
        ),
      );
      addTearDown(frame.dispose);
      Widget scene(LiquidGlassSettings settings) => Directionality(
        textDirection: TextDirection.ltr,
        child: LiquidGlassTheme(
          brightness: Brightness.dark,
          child: Center(
            child: LiquidGlassLayer.live(
              frame: frame,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LiquidGlass(
                    shape: LiquidOval(),
                    tint: _tint,
                    child: SizedBox.square(dimension: 44),
                  ),
                  Builder(
                    builder: (context) {
                      frame.value = LiquidGlassLayerFrame(settings: settings);
                      return const LiquidGlass(
                        shape: LiquidOval(),
                        child: SizedBox.square(dimension: 44),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(scene(const LiquidGlassSettings.ios27Regular()));
      expect(
        _drawn(tester).map((shape) => shape.shadows),
        everyElement(isNotEmpty),
      );

      await tester.pumpWidget(scene(const LiquidGlassSettings.ios27Clear()));
      const clear = GlassColorModel.ios27Clear(brightness: Brightness.dark);
      final [tinted, plain] = _drawn(tester);
      expect(
        tinted.appearance,
        const GlassAppearance(
          tint: _tint,
          colorModel: clear,
        ).wear(const Size.square(44)),
      );
      expect(
        plain.appearance,
        const GlassAppearance(colorModel: clear).wear(const Size.square(44)),
      );
      expect([tinted.shadows, plain.shadows], everyElement(isEmpty));
      expect(tester.takeException(), isNull);
    });
  });

  test('settings compare by value', () {
    expect(
      const LiquidGlassSettings.ios27Knob(lift: 0.5),
      const LiquidGlassSettings.ios27Knob(lift: 0.5),
    );
    expect(
      const LiquidGlassSettings.ios27Knob(lift: 0.5),
      isNot(const LiquidGlassSettings.ios27Thumb(lift: 0.5)),
    );
    expect(
      const LiquidGlassSettings.ios27Regular(),
      isNot(const LiquidGlassSettings.ios27Regular(castsShadow: false)),
    );
    expect(
      const LiquidGlassSettings.custom(
        colorModel: LiquidGlassColorModel.ios27Clear(),
        shadows: [LiquidGlassShadow(blurRadius: 4)],
      ),
      const LiquidGlassSettings.custom(
        colorModel: LiquidGlassColorModel.ios27Clear(),
        shadows: [LiquidGlassShadow(blurRadius: 4)],
      ),
    );
    expect(
      const LiquidGlassLayerFrame(
        settings: LiquidGlassSettings.ios27Lens(lift: 0.25),
      ),
      const LiquidGlassLayerFrame(
        settings: LiquidGlassSettings.ios27Lens(lift: 0.25),
      ),
    );
    expect(
      listEquals(
        [const LiquidGlassShapeFrame(shape: LiquidOval(), visibility: 0.5)],
        [const LiquidGlassShapeFrame(shape: LiquidOval(), visibility: 0.5)],
      ),
      isTrue,
    );
  });
}
