import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_color.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/widgets/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  final binding = SubmittedSceneBinding();
  const settings = GlassOptics(blur: 4);
  const appearance = GlassAppearance(
    colorModel: GlassColorModel.direct(
      brightness: Brightness.light,
      saturation: 1.1,
    ),
  );

  testWidgets('fake shapes share one parent backdrop filter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: settings,
          defaultAppearance: appearance,
          child: Row(
            children: [
              RawGlass(
                shape: LiquidOval(),
                child: SizedBox(width: 80, height: 60),
              ),
              RawGlass(
                shape: LiquidRoundedRectangle(radius: 16),
                child: SizedBox(width: 100, height: 60),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    expect(layer.debugBackdropFilterLayer, isNotNull);
  });

  testWidgets('fading shape keeps its render object in the shared layer', (
    tester,
  ) async {
    final visibility = ValueNotifier(0.5);
    addTearDown(visibility.dispose);

    int glassRenderObjectCount() =>
        tester.allRenderObjects.whereType<RenderLiquidGlass>().toSet().length;

    // Excludes the composition-probe seed layer; inside a native seed's pass
    // a filter keeps only what follows its blur, which can be a ColorFilter.
    int backdropFilterCount() => tester.layers
        .whereType<BackdropFilterLayer>()
        .where((layer) => layer is! OpacitySeedLayer)
        .length;

    Widget build() => MaterialApp(
      home: RawGlassLayer(
        fake: true,
        settings: settings,
        // A shape whose only override is visibility shares the layer's
        // backdrop transfer once it is fully visible again.
        defaultAppearance: const GlassAppearance(
          colorModel: GlassColorModel.direct(
            brightness: Brightness.light,
          ),
        ),
        child: LiquidGlassBlendGroup(
          child: Row(
            children: [
              const RawGlass(
                shape: LiquidOval(),
                child: SizedBox(width: 80, height: 60),
              ),
              ValueListenableBuilder<double>(
                valueListenable: visibility,
                builder: (_, value, _) => RawGlass(
                  appearance: GlassAppearance(
                    colorModel: const GlassColorModel.direct(
                      brightness: Brightness.light,
                    ),
                    visibility: value,
                  ),
                  shape: const LiquidOval(),
                  child: const SizedBox(width: 80, height: 60),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(build());
    await tester.pump();
    expect(glassRenderObjectCount(), 2);
    final fadingCount = backdropFilterCount();

    visibility.value = 1;
    await tester.pump();
    expect(glassRenderObjectCount(), 2);
    expect(
      backdropFilterCount(),
      fadingCount - 1,
      reason:
          'At visibility 1 the per-shape fading backdrop is released, '
          'leaving only the shared union backdrop.',
    );
  });

  testWidgets('shared fake glass casts its shadows under the glass', (
    tester,
  ) async {
    const key = ValueKey('fake');
    Widget scene({required bool shadows}) => MaterialApp(
      home: ColoredBox(
        color: Colors.white,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 160,
              height: 120,
              child: Center(
                child: RawGlassLayer(
                  fake: true,
                  settings: settings,
                  defaultAppearance: appearance,
                  child: RawGlass(
                    shape: const LiquidRoundedRectangle(radius: 16),
                    shadows: [
                      if (shadows)
                        const ShapeShadow(
                          offset: Offset(0, 8),
                          blurRadius: 12,
                        ),
                    ],
                    child: const SizedBox(width: 100, height: 60),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Future<int> belowGlass({required bool shadows}) async {
      await tester.pumpWidget(scene(shadows: shadows));
      await tester.pump();
      final pixels = await boundaryPixels(tester, find.byKey(key));
      // The alpha of the pixel 4 points under the glass's bottom edge: the
      // boundary holds only what the glass paints.
      return pixels[((60 + 30 + 4) * 160 + 80) * 4 + 3];
    }

    expect(await belowGlass(shadows: false), 0);
    expect(await belowGlass(shadows: true), greaterThan(0));
  }, skip: skipProperGlassTests);

  testWidgets('fake content remains above the analytic surface', (
    tester,
  ) async {
    const key = ValueKey('fake');
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: RawGlassLayer(
              fake: true,
              settings: settings,
              defaultAppearance: appearance,
              child: RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 24),
                child: ColoredBox(
                  color: Color(0xFFFF0000),
                  child: SizedBox(width: 120, height: 70),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final pixels = await boundaryPixels(tester, find.byKey(key));
    const middle = (35 * 120 + 60) * 4;
    expect(pixels.sublist(middle, middle + 3), [255, 0, 0]);
  }, skip: skipProperGlassTests);

  testWidgets('nested fake own layer remains above its parent surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: settings,
          defaultAppearance: appearance,
          child: RawGlass(
            shape: LiquidRoundedRectangle(radius: 24),
            child: SizedBox(
              width: 180,
              height: 80,
              child: Center(
                child: RawGlassLayer(
                  fake: true,
                  settings: GlassOptics(
                    blur: 0,
                  ),
                  child: RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox.square(dimension: 48),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layers = tester
        .renderObjectList<RenderConsolidatedFakeGlassLayer>(
          find.byType(ConsolidatedFakeGlassLayer),
        )
        .toList();
    expect(layers, hasLength(2));
    expect(layers.last.debugSurfaceShader, isNotNull);
  });

  testWidgets('fake backdrop transfer leaves tint in the surface pass', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: GlassOptics(
            blur: 4,
          ),
          defaultAppearance: GlassAppearance(
            colorModel: GlassColorModel.direct(
              brightness: Brightness.light,
              saturation: 0.8,
            ),
            tint: Color.fromARGB(96, 220, 240, 255),
          ),
          child: RawGlass(
            shape: LiquidOval(),
            child: SizedBox(width: 80, height: 60),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer),
    );
    expect(layer.debugSurfaceShader, isNotNull);
  });

  testWidgets('tint alone never adds a backdrop sample', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: GlassOptics(
            blur: 0,
          ),
          defaultAppearance: GlassAppearance(
            colorModel: GlassColorModel.direct(
              brightness: Brightness.light,
            ),
            tint: Color.fromARGB(96, 220, 240, 255),
          ),
          child: RawGlass(
            shape: LiquidOval(),
            child: SizedBox(width: 80, height: 60),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    expect(layer.debugBackdropFilterLayer, isNull);
  });

  testWidgets('zero shape visibility removes the fake backdrop clip', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: GlassOptics(blur: 8),
          defaultAppearance: GlassAppearance(
            colorModel: GlassColorModel.direct(
              brightness: Brightness.light,
            ),
          ),
          child: RawGlass(
            appearance: GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
              visibility: 0,
            ),
            shape: LiquidOval(),
            shadows: [ShapeShadow(blurRadius: 20)],
            child: SizedBox(width: 80, height: 60),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    expect(layer.debugClipBounds, isNull);
    expect(layer.debugBackdropFilterLayer, isNull);
  });

  testWidgets(
    'a shape appearance the shared transfer cannot serve gets its own pass',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RawGlassLayer(
            fake: true,
            settings: settings,
            defaultAppearance: GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
            ),
            child: Row(
              children: [
                RawGlass(
                  appearance: GlassAppearance(
                    colorModel: GlassColorModel.direct(
                      brightness: Brightness.light,
                      saturation: 2,
                    ),
                  ),
                  shape: LiquidOval(),
                  child: SizedBox(width: 80, height: 60),
                ),
                RawGlass(
                  shape: LiquidOval(),
                  child: SizedBox(width: 80, height: 60),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
        find.byType(ConsolidatedFakeGlassLayer).last,
      );
      // The shared filter keeps serving the matching shape, while the
      // diverging shape gets its own clipped backdrop pass.
      expect(layer.debugBackdropFilterLayer, isNotNull);
      expect(layer.debugSeparateBackdropLayers, hasLength(1));

      // The diverging shape is excluded from the shared union clip so the
      // layer's transfer is not applied to it twice.
      final divergingCenter = tester.getCenter(
        find.byWidgetPredicate(
          (widget) => widget is RawGlass && widget.appearance != null,
        ),
      );
      final matchingCenter = tester.getCenter(
        find.byWidgetPredicate(
          (widget) => widget is RawGlass && widget.appearance == null,
        ),
      );
      expect(
        layer.debugClipPath!.contains(
          layer.globalToLocal(divergingCenter),
        ),
        isFalse,
      );
      expect(
        layer.debugClipPath!.contains(layer.globalToLocal(matchingCenter)),
        isTrue,
      );
    },
  );

  testWidgets(
    'a shape appearance can need a backdrop pass the layer default does not',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RawGlassLayer(
            fake: true,
            settings: GlassOptics(blur: 0),
            defaultAppearance: GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
            ),
            child: RawGlass(
              appearance: GlassAppearance(
                colorModel: GlassColorModel.direct(
                  brightness: Brightness.light,
                  saturation: 2,
                ),
              ),
              shape: LiquidOval(),
              child: SizedBox(width: 80, height: 60),
            ),
          ),
        ),
      );
      await tester.pump();

      final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
        find.byType(ConsolidatedFakeGlassLayer).last,
      );
      expect(
        layer.debugBackdropFilterLayer,
        isNull,
        reason: 'The layer default has no backdrop effect to share.',
      );
      expect(layer.debugSeparateBackdropLayers, hasLength(1));
    },
  );

  testWidgets('a fading shape keeps its own backdrop transfer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: GlassOptics(blur: 0),
          defaultAppearance: GlassAppearance(
            colorModel: GlassColorModel.direct(
              brightness: Brightness.light,
            ),
          ),
          child: RawGlass(
            appearance: GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
                saturation: 2,
              ),
              visibility: 0.5,
            ),
            shape: LiquidOval(),
            child: SizedBox(width: 80, height: 60),
          ),
        ),
      ),
    );
    await tester.pump();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    // Without the shape's own saturation the filter would be identity and
    // no pass would exist.
    expect(layer.debugSeparateBackdropLayers, hasLength(1));
  });

  testWidgets(
    'an overlapping diverging shape applies its own transfer once',
    (tester) async {
      // Shared shapes desaturate the red background to gray; the
      // diverging shape over-saturates it. If it sampled the shared
      // filter's output, the overlap would stay gray instead of red.
      final boundaryKey = GlobalKey();
      Widget buildLayer() => const RawGlassLayer(
        fake: true,
        settings: GlassOptics(
          blur: 0,
        ),
        defaultAppearance: GlassAppearance(
          colorModel: GlassColorModel.direct(
            brightness: Brightness.light,
            saturation: 0,
            contourStrength: 0,
          ),
        ),
        child: Stack(
          children: [
            Align(
              alignment: Alignment(-0.4, 0),
              child: RawGlass(
                shape: LiquidOval(),
                child: SizedBox(width: 200, height: 200),
              ),
            ),
            Align(
              alignment: Alignment(0.4, 0),
              child: RawGlass(
                appearance: GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    saturation: 2,
                    contourStrength: 0,
                  ),
                ),
                shape: LiquidOval(),
                child: SizedBox(width: 200, height: 200),
              ),
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: boundaryKey,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Colors.red),
                ),
                Center(
                  child: SizedBox(
                    width: 500,
                    height: 400,
                    child: buildLayer(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
        find.byType(ConsolidatedFakeGlassLayer).last,
      );
      // Both filters share the layer's capture.
      final sharedKey = layer.debugBackdropFilterLayer!.backdropKey;
      expect(sharedKey, isNotNull);
      expect(
        layer.debugSeparateBackdropLayers.single.backdropKey,
        same(sharedKey),
      );

      final image =
          await (boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage();
      final data = await tester.runAsync(image.toByteData);
      (int, int, int) pixel(double x, double y) {
        final i = (y.round() * image.width + x.round()) * 4;
        return (
          data!.getUint8(i),
          data.getUint8(i + 1),
          data.getUint8(i + 2),
        );
      }

      final sharedOnly = pixel(290, 300);
      final separateOnly = pixel(510, 300);
      final overlap = pixel(400, 300);
      image.dispose();
      await tester.pumpWidget(const SizedBox.shrink());

      // The shared transfer desaturates the red background to gray.
      expect((sharedOnly.$1 - sharedOnly.$2).abs(), lessThan(12));
      // The diverging shape's own transfer keeps it red.
      expect(separateOnly.$1, greaterThan(200));
      // Overlapping pixels get the diverging shape's transfer applied to
      // the unmodified backdrop — not the shared filter's gray output.
      expect(
        overlap.$1,
        closeTo(separateOnly.$1, 12),
        reason: 'Compounded transfers would show gray, not red.',
      );
      expect(overlap.$2, closeTo(separateOnly.$2, 12));
      expect(overlap.$3, closeTo(separateOnly.$3, 12));
    },
  );

  testWidgets('fake parent updates and releases its backdrop filter', (
    tester,
  ) async {
    final value = ValueNotifier((settings: settings, appearance: appearance));
    addTearDown(value.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home:
            ValueListenableBuilder<
              ({GlassOptics settings, GlassAppearance appearance})
            >(
              valueListenable: value,
              builder: (_, value, __) => RawGlassLayer(
                fake: true,
                settings: value.settings,
                defaultAppearance: value.appearance,
                child: const RawGlass(
                  shape: LiquidOval(),
                  child: SizedBox(width: 80, height: 60),
                ),
              ),
            ),
      ),
    );
    await tester.pump();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    final initialFilterLayer = layer.debugBackdropFilterLayer;
    final initialClipPath = layer.debugClipPath;
    expect(initialFilterLayer, isNotNull);
    expect(initialClipPath, isNotNull);

    value.value = (
      settings: settings.copyWith(blur: 8),
      appearance: appearance,
    );
    await tester.pump();
    expect(layer.debugBackdropFilterLayer, same(initialFilterLayer));
    expect(
      layer.debugClipPath,
      same(initialClipPath),
      reason: 'Material-only changes must reuse transformed shape geometry.',
    );

    value.value = (
      settings: settings.copyWith(blur: 0),
      appearance: const GlassAppearance(
        colorModel: GlassColorModel.direct(brightness: Brightness.light),
      ),
    );
    await tester.pump();
    expect(layer.debugBackdropFilterLayer, isNull);
  });

  testWidgets('resizing a fake layer reuses its coordinate-free filter', (
    tester,
  ) async {
    final size = ValueNotifier(const Size(180, 120));
    addTearDown(size.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: ValueListenableBuilder<Size>(
            valueListenable: size,
            builder: (_, value, __) => SizedBox.fromSize(
              size: value,
              child: const RawGlassLayer(
                fake: true,
                settings: settings,
                child: Center(
                  child: RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox(width: 80, height: 60),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    final initialFilter = layer.debugBackdropFilterLayer!.filter;

    size.value = const Size(260, 180);
    await tester.pump();

    expect(layer.debugBackdropFilterLayer!.filter, same(initialFilter));
  });

  test('native color matrix matches Rec.709 saturation algebra', () {
    const saturation = 0.8;
    final matrix = fakeGlassColorMatrix(saturation: saturation);
    const background = (0.17, 0.53, 0.91);

    double channel(int row) =>
        matrix[row * 5] * background.$1 +
        matrix[row * 5 + 1] * background.$2 +
        matrix[row * 5 + 2] * background.$3 +
        matrix[row * 5 + 4] / 255;

    const mixed = background;
    final luminance =
        mixed.$1 * lumaWeights.$1 +
        mixed.$2 * lumaWeights.$2 +
        mixed.$3 * lumaWeights.$3;
    final expected = (
      luminance + (mixed.$1 - luminance) * saturation,
      luminance + (mixed.$2 - luminance) * saturation,
      luminance + (mixed.$3 - luminance) * saturation,
    );
    expect(channel(0), closeTo(expected.$1, 1e-12));
    expect(channel(1), closeTo(expected.$2, 1e-12));
    expect(channel(2), closeTo(expected.$3, 1e-12));
  });

  test('native color matrix approximates transmission gamma at midtones', () {
    final matrix = fakeGlassColorMatrix(
      saturation: 1,
      transmissionGamma: 0.9,
    );

    double channel(double input) => matrix[0] * input + matrix[4] / 255;

    expect(channel(0.25), closeTo(math.pow(0.25, 0.9), 1e-12));
    expect(channel(0.75), closeTo(math.pow(0.75, 0.9), 1e-12));
    expect(channel(0.5), greaterThan(0.5));
  });

  test('iOS 27 face matrix reproduces the native light solid palette', () {
    const model = GlassColorModel.ios27Regular(
      brightness: Brightness.light,
    );
    final recipe = recipeOf(
      (model.wornAt(double.infinity) as WornRecipe).look,
      (slider: 0, reduceTransparency: false),
    );
    final matrix = fakeGlassFaceMatrix(
      face: recipe.face,
      bleed: recipe.bleed,
    );
    List<double> apply(List<int> rgb) => [
      for (var row = 0; row < 3; row++)
        ((matrix[row * 5] * rgb[0] +
                            matrix[row * 5 + 1] * rgb[1] +
                            matrix[row * 5 + 2] * rgb[2]) /
                        255 +
                    matrix[row * 5 + 4] / 255)
                .clamp(0.0, 1.0) *
            255,
    ];
    // Face means of the pinned iOS 27 toolbar_solid_palette capture.
    const measured = <List<int>, List<double>>{
      [0, 0, 0]: [101.9, 101.9, 101.9],
      [51, 51, 51]: [135.0, 135.0, 135.0],
      [153, 153, 153]: [197.6, 197.6, 197.6],
      [255, 255, 255]: [252.8, 252.8, 252.8],
      [239, 68, 68]: [255.0, 124.7, 124.7],
      [34, 197, 94]: [56.9, 247.3, 126.7],
      [59, 130, 246]: [103.8, 187.6, 255.0],
    };
    for (final entry in measured.entries) {
      final output = apply(entry.key);
      for (var channel = 0; channel < 3; channel++) {
        expect(
          output[channel],
          // The matrix replaces the face's roll-off by its least-squares
          // line: within 8 levels of the capture, 5 on greys.
          closeTo(entry.value[channel], 8),
          reason: '${entry.key} channel $channel',
        );
      }
    }
  });

  test('native color matrix fades filtered backdrop premultiplied', () {
    final full = fakeGlassColorMatrix(
      saturation: 1,
    );
    final half = fakeGlassColorMatrix(
      saturation: 1,
      opacity: 0.5,
    );

    for (var index = 0; index < full.length; index++) {
      expect(
        half[index],
        closeTo(index == 18 ? full[index] * 0.5 : full[index], 1e-12),
      );
    }
  });

  testWidgets('shape movement reuses its analytic fake shader', (
    tester,
  ) async {
    final offset = ValueNotifier(Offset.zero);
    final settings = ValueNotifier(
      const GlassOptics(blur: 0),
    );
    addTearDown(offset.dispose);
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<GlassOptics>(
          valueListenable: settings,
          builder: (_, value, __) => RawGlassLayer(
            fake: true,
            settings: value,
            child: ValueListenableBuilder<Offset>(
              valueListenable: offset,
              builder: (_, value, __) => Transform.translate(
                offset: value,
                child: const RawGlass(
                  shape: LiquidOval(),
                  child: SizedBox(width: 80, height: 60),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    final initialShader = layer.debugSurfaceShader;
    expect(initialShader, isNotNull);

    offset.value = const Offset(32, 18);
    await tester.pump();
    expect(layer.debugSurfaceShader, same(initialShader));

    settings.value = settings.value.copyWith(sliderPosition: 0.75);
    await tester.pump();
    expect(layer.debugSurfaceShader, same(initialShader));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('fake parent clip follows a shape moving inside the layer', (
    tester,
  ) async {
    final offset = ValueNotifier(Offset.zero);
    addTearDown(offset.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: RawGlassLayer(
          fake: true,
          settings: settings,
          child: ValueListenableBuilder<Offset>(
            valueListenable: offset,
            builder: (_, value, __) => Align(
              alignment: Alignment.topLeft,
              child: Transform.translate(
                offset: value,
                child: const RawGlass(
                  shape: LiquidOval(),
                  child: SizedBox(width: 80, height: 60),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    final initialBounds = layer.debugClipBounds!;
    final initialClipPath = layer.debugClipPath;

    offset.value = const Offset(48, 27);
    await tester.pump();

    expect(
      layer.debugClipBounds!.shift(layer.debugCompositorTranslation).topLeft -
          initialBounds.topLeft,
      const Offset(48, 27),
    );
    expect(layer.debugClipBounds!.size, initialBounds.size);
    expect(
      layer.debugClipPath,
      isNot(same(initialClipPath)),
      reason: 'A shape-local transform must rebuild the union clip.',
    );
  });

  testWidgets('moving the complete fake layer preserves its local clip', (
    tester,
  ) async {
    final offset = ValueNotifier(Offset.zero);
    addTearDown(offset.dispose);

    Widget build(Offset value) => MaterialApp(
      home: Transform.translate(
        offset: value,
        child: const RawGlassLayer(
          fake: true,
          settings: settings,
          child: Align(
            alignment: Alignment.topLeft,
            child: RawGlass(
              shape: LiquidOval(),
              child: SizedBox(width: 80, height: 60),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(build(offset.value));
    await tester.pump();
    final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
      find.byType(ConsolidatedFakeGlassLayer).last,
    );
    final initialLocalBounds = layer.debugClipBounds!;
    final initialWorldBounds = MatrixUtils.transformRect(
      layer.getTransformTo(null),
      initialLocalBounds,
    );

    offset.value = const Offset(35, 21);
    await tester.pumpWidget(build(offset.value));
    await tester.pump();

    expect(layer.debugClipBounds, initialLocalBounds);
    final movedWorldBounds = MatrixUtils.transformRect(
      layer.getTransformTo(null),
      layer.debugClipBounds!,
    );
    expect(
      movedWorldBounds.topLeft - initialWorldBounds.topLeft,
      const Offset(35, 21),
    );
  });

  testWidgets(
    'one moving grouped shape refreshes the fake effect in the same frame',
    (tester) async {
      final offset = ValueNotifier(Offset.zero);
      final scale = ValueNotifier<double>(1);
      final hidden = ValueNotifier(false);
      addTearDown(offset.dispose);
      addTearDown(scale.dispose);
      addTearDown(hidden.dispose);

      const movingKey = Key('moving');
      const stationaryKey = Key('stationary');

      Widget build() => MaterialApp(
        home: ColoredBox(
          color: Colors.black,
          child: RawGlassLayer(
            fake: true,
            settings: settings,
            defaultAppearance: const GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
              tint: Color.fromARGB(255, 255, 255, 255),
            ),
            child: LiquidGlassBlendGroup(
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: hidden,
                      builder: (_, value, __) => RepaintBoundary(
                        child: RawGlass(
                          key: stationaryKey,
                          appearance: value
                              ? const GlassAppearance(
                                  colorModel: GlassColorModel.direct(
                                    brightness: Brightness.light,
                                  ),
                                  visibility: 0,
                                )
                              : null,
                          shape: const LiquidOval(),
                          child: const SizedBox(width: 80, height: 60),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 300),
                      child: ValueListenableBuilder<Offset>(
                        valueListenable: offset,
                        builder: (_, value, __) => RepaintBoundary(
                          child: Transform.translate(
                            offset: value,
                            child: ValueListenableBuilder<double>(
                              valueListenable: scale,
                              builder: (_, scaleValue, __) => Transform.scale(
                                scale: scaleValue,
                                child: const RawGlass(
                                  key: movingKey,
                                  shape: LiquidOval(),
                                  child: SizedBox(
                                    width: 80,
                                    height: 60,
                                    child: Center(
                                      child: ColoredBox(
                                        color: Colors.red,
                                        child: SizedBox.square(dimension: 10),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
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
      );

      tester.view
        ..physicalSize = const Size(800, 600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      binding
        ..captureWidth = 800
        ..captureHeight = 600;

      await tester.pumpWidget(build());
      await tester.pumpAndSettle();

      final layer = tester.renderObject<RenderConsolidatedFakeGlassLayer>(
        find.byType(ConsolidatedFakeGlassLayer).last,
      );

      Offset localCenter(Key key) =>
          layer.globalToLocal(tester.getCenter(find.byKey(key)));

      bool clipContains(Offset local) => layer.debugClipPath!.contains(local);

      final stationary = localCenter(stationaryKey);
      expect(clipContains(stationary), isTrue);
      expect(clipContains(localCenter(movingKey)), isTrue);

      final paintCount = layer.debugPaintCount;
      var previous = localCenter(movingKey);
      final previousGlobal = tester.getCenter(find.byKey(movingKey));
      binding
        ..captured = null
        ..captureNextScene = true;
      offset.value = const Offset(48, 27);
      await tester.pump();
      var moved = localCenter(movingKey);
      final movedGlobal = tester.getCenter(find.byKey(movingKey));

      expect(binding.captured, isNotNull);
      final image = (await tester.runAsync(() => binding.captured!))!;
      final bytes = (await tester.runAsync(image.toByteData))!;
      int channel(Offset at, int channel) => bytes.getUint8(
        (at.dy.round() * image.width + at.dx.round()) * 4 + channel,
      );
      void expectPixel(Offset at, int r, int g, int b) {
        expect(channel(at, 0), closeTo(r, 3));
        expect(channel(at, 1), closeTo(g, 3));
        expect(channel(at, 2), closeTo(b, 3));
      }

      expectPixel(movedGlobal, 244, 67, 54);
      expectPixel(movedGlobal + const Offset(0, -17), 255, 255, 255);
      expectPixel(previousGlobal, 0, 0, 0);
      expectPixel(tester.getCenter(find.byKey(stationaryKey)), 255, 255, 255);
      image.dispose();

      expect(clipContains(moved), isTrue);
      expect(clipContains(previous), isFalse);
      expect(clipContains(stationary), isTrue);
      expect(layer.debugPaintCount, paintCount);

      previous = moved;
      offset.value = const Offset(96, 54);
      await tester.pump();
      moved = localCenter(movingKey);
      expect(clipContains(moved), isTrue);
      expect(clipContains(previous), isFalse);
      expect(layer.debugPaintCount, paintCount);

      final settledClip = layer.debugClipPath;
      await tester.pump();
      expect(layer.debugPaintCount, paintCount);
      expect(layer.debugClipPath, same(settledClip));

      scale.value = 1.5;
      final preScaleBounds = layer.debugClipBounds!;
      await tester.pump();
      expect(layer.debugPaintCount, paintCount);
      expect(layer.debugClipBounds!.size, isNot(preScaleBounds.size));
      expect(clipContains(localCenter(movingKey)), isTrue);
      expect(clipContains(stationary), isTrue);

      hidden.value = true;
      await tester.pump();
      expect(clipContains(stationary), isFalse);
      expect(clipContains(localCenter(movingKey)), isTrue);

      hidden.value = false;
      await tester.pump();
      expect(clipContains(stationary), isTrue);
    },
  );
}
