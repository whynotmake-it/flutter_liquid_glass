import 'package:alchemist/alchemist.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/render_liquid_glass_geometry.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  group('LiquidGlass', () {
    testWidgets('settingsOf reads the settings of the nearest layer', (
      tester,
    ) async {
      const settings = GlassOptics(refractionHeight: 12);
      late GlassOptics seen;
      await tester.pumpWidget(
        RawGlassLayer(
          settings: settings,
          child: Builder(
            builder: (context) {
              seen = RawGlassLayer.settingsOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen, settings);
    });

    testWidgets('a shape rebuilds with the default appearance of its layer '
        'and not with the settings', (tester) async {
      var builds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is RawGlass) builds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      Widget layer({double height = 20, double visibility = 1}) =>
          RawGlassLayer(
            settings: GlassOptics(refractionHeight: height),
            defaultAppearance: GlassAppearance(
              colorModel: const GlassColorModel.direct(
                brightness: Brightness.light,
              ),
              visibility: visibility,
            ),
            child: const RawGlass(
              shape: LiquidOval(),
              child: SizedBox.square(dimension: 80),
            ),
          );
      await tester.pumpWidget(layer());
      builds = 0;
      await tester.pumpWidget(layer(height: 10));
      expect(builds, 0);
      await tester.pumpWidget(layer(height: 10, visibility: 0.5));
      expect(builds, 1);
    });

    testWidgets('fake layer retains its painted subtree', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RawGlassLayer(
            fake: true,
            child: RawGlass(
              shape: LiquidOval(),
              child: SizedBox.square(dimension: 80),
            ),
          ),
        ),
      );

      final scope = tester.element(find.byType(LiquidGlassRenderScope));
      Element? parent;
      scope.visitAncestorElements((ancestor) {
        parent = ancestor;
        return false;
      });

      expect(parent!.widget, isA<RepaintBoundary>());
    });

    testWidgets(
      'standalone shapes share a layer without a dummy blend group',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: RawGlassLayer(
              child: Row(
                children: [
                  RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox.square(dimension: 80),
                  ),
                  RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox.square(dimension: 80),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(RawGlassLayer), findsOneWidget);
        expect(find.byType(LiquidGlassBlendGroup), findsNothing);
      },
    );

    testWidgets('gives nested glass an ordered material pass', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RawGlassLayer(
            fake: true,
            child: RawGlass(
              shape: LiquidOval(),
              child: RawGlass(
                shape: LiquidOval(),
                child: SizedBox.square(dimension: 40),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(RawGlassLayer), findsNWidgets(2));
    });

    testWidgets('a layer of its own stays valid inside a body', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RawGlassLayer(
            fake: true,
            child: RawGlass(
              shape: LiquidOval(),
              child: RawGlassLayer(
                fake: true,
                child: RawGlass(
                  shape: LiquidOval(),
                  child: SizedBox.square(dimension: 40),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(RawGlassLayer), findsNWidgets(2));
    });

    test('can be used', () async {
      expect(
        const RawGlass(shape: LiquidOval(), child: SizedBox()),
        isA<Widget>(),
      );
    });

    testWidgets(
      'initializes Flutter GPU asynchronously after the first surface frame',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: RawGlassLayer(
              child: RawGlass(
                shape: LiquidOval(),
                child: SizedBox.square(dimension: 100),
              ),
            ),
          ),
        );

        final initialScope = tester.widget<LiquidGlassRenderScope>(
          find.byType(LiquidGlassRenderScope),
        );
        if (initialScope.fake) {
          // Shader-bundle I/O completes on the host event loop rather than the
          // fake clock advanced by pump durations. A warm cache may already
          // have selected the real renderer during pumpWidget.
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(seconds: 1)),
          );
          await tester.pump();
        }

        expect(
          tester
              .widget<LiquidGlassRenderScope>(
                find.byType(LiquidGlassRenderScope),
              )
              .fake,
          isFalse,
        );
      },
      skip: skipProperGlassTests,
    );

    testWidgets(
      'reuses real textures and releases them when switching to fake',
      (tester) async {
        final fake = ValueNotifier(false);
        final revision = ValueNotifier(0);
        addTearDown(fake.dispose);
        addTearDown(revision.dispose);
        final initialRenderers =
            FlutterGpuGeometryRenderer.debugActiveRendererCount;
        final initialGeometryTextures =
            FlutterGpuGeometryRenderer.debugActiveAtlasCount;

        Widget app() => MaterialApp(
          home: AnimatedBuilder(
            animation: Listenable.merge([fake, revision]),
            // Two shapes, so the layer's geometry is an atlas: one shape
            // holds no texture.
            builder: (_, __) => RawGlassLayer(
              fake: fake.value,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox.square(dimension: 100),
                  ),
                  SizedBox(width: 16),
                  RawGlass(
                    shape: LiquidOval(),
                    child: SizedBox.square(dimension: 100),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpWidget(app());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 1)),
        );
        await tester.pump();
        await tester.pump();

        final renderObject = tester.allRenderObjects
            .whereType<RenderLiquidGlassLayer>()
            .last;
        final renderer = renderObject.gpuGeometryRenderer;
        final renderShader = renderObject.debugBackdropShader;
        final renderCount = renderer.debugRenderCount;
        expect(
          FlutterGpuGeometryRenderer.debugActiveRendererCount,
          initialRenderers + 1,
        );
        expect(
          FlutterGpuGeometryRenderer.debugActiveAtlasCount,
          initialGeometryTextures + 1,
        );

        // An unchanged real layer keeps its geometry texture and does not
        // submit another geometry pass. Rebuilding with an equivalent shader
        // asset list must also retain the same shader instance.
        revision.value++;
        await tester.pump();
        expect(renderer.debugRenderCount, renderCount);
        expect(renderObject.debugBackdropShader, same(renderShader));
        expect(renderShader.debugDisposed, isFalse);
        expect(
          FlutterGpuGeometryRenderer.debugActiveAtlasCount,
          initialGeometryTextures + 1,
        );

        fake.value = true;
        await tester.pump();
        await tester.pump();
        expect(renderer.debugDisposed, isTrue);
        expect(renderShader.debugDisposed, isTrue);
        expect(
          FlutterGpuGeometryRenderer.debugActiveRendererCount,
          initialRenderers,
        );
        expect(
          FlutterGpuGeometryRenderer.debugActiveAtlasCount,
          initialGeometryTextures,
        );

        // A later real selection gets a fresh owner; fake mode never keeps the
        // retired real texture around merely to make this transition cheaper.
        fake.value = false;
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 1)),
        );
        await tester.pump();
        await tester.pump();
        final replacementRenderObject = tester.allRenderObjects
            .whereType<RenderLiquidGlassLayer>()
            .last;
        final replacement = replacementRenderObject.gpuGeometryRenderer;
        final replacementShader = replacementRenderObject.debugBackdropShader;
        expect(replacement, isNot(same(renderer)));

        await tester.pumpWidget(const SizedBox());
        expect(replacement.debugDisposed, isTrue);
        expect(replacementShader.debugDisposed, isTrue);
        expect(
          FlutterGpuGeometryRenderer.debugActiveRendererCount,
          initialRenderers,
        );
        expect(
          FlutterGpuGeometryRenderer.debugActiveAtlasCount,
          initialGeometryTextures,
        );
      },
      skip: skipProperGlassTests,
    );

    testWidgets(
      'writes looks beside the atlas only for differing appearances',
      (tester) async {
        final appearanceMode = ValueNotifier(0);
        addTearDown(appearanceMode.dispose);

        Widget app() => MaterialApp(
          home: AnimatedBuilder(
            animation: appearanceMode,
            builder: (_, __) => RawGlassLayer(
              defaultAppearance: const GlassAppearance(
                colorModel: GlassColorModel.direct(
                  brightness: Brightness.light,
                ),
              ),
              child: LiquidGlassBlendGroup(
                blend: 24,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const RawGlass(
                      shape: LiquidOval(),
                      child: SizedBox.square(dimension: 80),
                    ),
                    RawGlass(
                      appearance: switch (appearanceMode.value) {
                        1 => const GlassAppearance(
                          colorModel: GlassColorModel.direct(
                            brightness: Brightness.light,
                          ),
                          tint: Color(0x804080FF),
                        ),
                        2 => const GlassAppearance(
                          tint: Color(0x804080FF),
                          colorModel: GlassColorModel.direct(
                            brightness: Brightness.light,
                            saturation: 1.5,
                          ),
                        ),
                        _ => null,
                      },
                      shape: const LiquidOval(),
                      child: const SizedBox.square(dimension: 80),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pumpWidget(app());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 1)),
        );
        await tester.pump();
        await tester.pump();

        RenderLiquidGlassLayer renderObject() =>
            tester.allRenderObjects.whereType<RenderLiquidGlassLayer>().last;
        // The looks the live draw reads.
        Object read() =>
            switch (renderObject().debugBackdropDraw.geometry.source) {
              AtlasGeometry(:final lease) => lease.looks,
              ComputedGeometry() => const <Object>[],
            };

        expect(renderObject().debugUsesShapeAppearances, isFalse);
        expect(renderObject().debugUsesTintOnlyAppearance, isFalse);
        expect(renderObject().debugLookImages, isEmpty);

        appearanceMode.value = 1;
        await tester.pump();
        await tester.pump();

        expect(renderObject().debugUsesShapeAppearances, isTrue);
        expect(renderObject().debugUsesTintOnlyAppearance, isTrue);
        final tint = renderObject().debugLookImages.single;
        final atlas = renderObject().debugPageImage!;
        expect((tint.width, tint.height), (atlas.width, atlas.height));
        expect(read(), [same(tint)]);

        appearanceMode.value = 2;
        await tester.pump();
        await tester.pump();

        expect(renderObject().debugUsesShapeAppearances, isTrue);
        expect(renderObject().debugUsesTintOnlyAppearance, isFalse);
        expect(renderObject().debugLookImages, hasLength(3));
        expect(read(), hasLength(3));

        appearanceMode.value = 0;
        await tester.pump();
        await tester.pump();

        // The atlas stays; glass that looks alike reads none of its looks.
        expect(renderObject().debugUsesShapeAppearances, isFalse);
        expect(read(), isEmpty);
      },
      skip: skipProperGlassTests,
    );

    group('LiquidRoundedSuperellipse', () {
      goldenTest(
        'should render a rounded superellipse with different refraction '
        'heights',
        skip: skipGoldenTests,
        fileName: 'rounded_superellipse_thicknesses',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            for (final height in [0.0, 5, 10, 15, 20, 40, 100])
              GoldenTestScenario(
                name: 'refraction height ${height.toStringAsFixed(0)}px',
                child: buildWithGridPaper(
                  RawGlassLayer(
                    settings: settingsWithoutLighting.copyWith(
                      refractionHeight: height.toDouble(),
                    ),
                    defaultAppearance: appearanceWithoutLighting,
                    child: const RawGlass(
                      shape: LiquidRoundedSuperellipse(
                        radius: 100,
                      ),
                      child: SizedBox.square(
                        dimension: 400,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

      goldenTest(
        'should render a rounded superellipse with different radii',
        skip: skipGoldenTests,
        fileName: 'rounded_superellipse_radii',
        pumpBeforeTest: pumpOnce,
        builder: () {
          final radii = [0.0, 50.0, 100.0, 200.0];
          return GoldenTestGroup(
            scenarioConstraints: testScenarioConstraints,
            children: [
              for (final radius in radii)
                GoldenTestScenario(
                  name: 'square shape radius ${radius.toStringAsFixed(0)}px',
                  child: buildWithGridPaper(
                    RawGlassLayer(
                      settings: settingsWithoutLighting.copyWith(
                        refractionHeight: 2,
                      ),
                      defaultAppearance: GlassAppearance(
                        tint: Colors.blue.withValues(alpha: 0.5),
                        colorModel: unlitDirect,
                      ),
                      child: RawGlass(
                        shape: LiquidRoundedSuperellipse(
                          radius: radius,
                        ),
                        child: SizedBox.square(
                          dimension: 400,
                          child: Container(
                            decoration: ShapeDecoration(
                              color: Colors.red.withValues(alpha: 0.5),
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(radius),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              for (final radius in radii)
                GoldenTestScenario(
                  name: 'wide shape radius ${radius.toStringAsFixed(0)}px',
                  child: buildWithGridPaper(
                    RawGlassLayer(
                      settings: settingsWithoutLighting.copyWith(
                        refractionHeight: 2,
                      ),
                      defaultAppearance: GlassAppearance(
                        tint: Colors.blue.withValues(alpha: 0.5),
                        colorModel: unlitDirect,
                      ),
                      child: LiquidGlassBlendGroup(
                        child: RawGlass(
                          shape: LiquidRoundedSuperellipse(
                            radius: radius,
                          ),
                          child: SizedBox.fromSize(
                            size: const Size(400, 200),
                            child: Container(
                              decoration: ShapeDecoration(
                                color: Colors.red.withValues(alpha: 0.5),
                                shape: RoundedSuperellipseBorder(
                                  borderRadius: BorderRadius.circular(radius),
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
          );
        },
      );
    });

    group('merging', () {
      goldenTest(
        'cut-out individual shadows paint below blended shading',
        skip: skipGoldenTests,
        fileName: 'layer_owned_cutout_blend_shadows',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            for (final enabled in [false, true])
              for (final background in [Colors.black, Colors.white])
                GoldenTestScenario(
                  name:
                      '${enabled ? 'cutout shadow' : 'no shadow'} · '
                      '${background == Colors.black ? 'black' : 'white'}',
                  child: ColoredBox(
                    color: background,
                    child: Center(
                      child: SizedBox(
                        width: 340,
                        height: 220,
                        child: RawGlassLayer(
                          settings: const GlassOptics.ios27Regular(
                            blur: 0,
                          ),
                          child: LiquidGlassBlendGroup(
                            blend: 36,
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 36,
                                  top: 72,
                                  child: RawGlass(
                                    shadows: enabled
                                        ? const [
                                            ShapeShadow(
                                              color: Color(0x08000000),
                                              offset: Offset(0, 4),
                                              blurRadius: 8,
                                              spreadRadius: -1,
                                            ),
                                          ]
                                        : const [],
                                    shape: const LiquidOval(),
                                    child: const SizedBox(
                                      width: 140,
                                      height: 100,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 138,
                                  top: 42,
                                  child: RawGlass(
                                    shadows: enabled
                                        ? const [
                                            ShapeShadow(
                                              color: Color(0x08000000),
                                              offset: Offset(0, 4),
                                              blurRadius: 8,
                                              spreadRadius: -1,
                                            ),
                                          ]
                                        : const [],
                                    shape: const LiquidRoundedSuperellipse(
                                      radius: 38,
                                    ),
                                    child: const SizedBox(
                                      width: 150,
                                      height: 120,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      );

      goldenTest(
        'directional bevel follows smooth-union geometry',
        skip: skipGoldenTests,
        fileName: 'directional_bevel_blend_group',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            for (final background in [Colors.black, Colors.white])
              GoldenTestScenario(
                name: background == Colors.black ? 'black' : 'white',
                child: ColoredBox(
                  color: background,
                  child: const Center(
                    child: SizedBox(
                      width: 340,
                      height: 220,
                      child: RawGlassLayer(
                        // Deliberately exaggerated, isolated material so the
                        // golden proves that the directional bevel follows
                        // the smooth-union SDF instead of a shape bounds box.
                        settings: GlassOptics.ios27Regular(
                          blur: 0,
                        ),
                        defaultAppearance: GlassAppearance(
                          colorModel: GlassColorModel.direct(
                            brightness: Brightness.light,
                            glintStrength: 0,
                            contourStrength: 0,
                            bevelShadowStrength: .12,
                          ),
                        ),
                        child: LiquidGlassBlendGroup(
                          blend: 36,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 36,
                                top: 72,
                                child: RawGlass(
                                  shape: LiquidOval(),
                                  child: SizedBox(width: 140, height: 100),
                                ),
                              ),
                              Positioned(
                                left: 138,
                                top: 42,
                                child: RawGlass(
                                  shape: LiquidRoundedSuperellipse(
                                    radius: 38,
                                  ),
                                  child: SizedBox(width: 160, height: 130),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

      goldenTest(
        'blended shapes stay inside the box around each pair',
        skip: skipGoldenTests,
        fileName: 'blend_without_bulge',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: BoxConstraints.tight(const Size(360, 200)),
          children: [
            for (final gap in [-40.0, -20.0, 0.0, 12.0, 30.0])
              GoldenTestScenario(
                name: 'equal rects, gap ${gap.toStringAsFixed(0)}',
                child: _blendPairScene(
                  gap: gap,
                  second: const LiquidRoundedSuperellipse(radius: 18),
                  secondSize: const Size(120, 80),
                ),
              ),
            for (final gap in [-10.0, 6.0])
              GoldenTestScenario(
                name: 'rect and circle, gap ${gap.toStringAsFixed(0)}',
                child: _blendPairScene(
                  gap: gap,
                  second: const LiquidOval(),
                  secondSize: const Size.square(64),
                ),
              ),
          ],
        ),
      );

      goldenTest(
        'shapes merge with different blend values',
        skip: skipGoldenTests,
        fileName: 'merging_blend_values',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            for (final blend in [0.0, 40.0, 80.0, 100.0])
              GoldenTestScenario(
                name: 'blend $blend',
                child: buildWithGridPaper(
                  RawGlassLayer(
                    settings: settingsWithoutLighting,
                    defaultAppearance: GlassAppearance(
                      tint: Colors.red.withValues(alpha: 0.5),
                      colorModel: unlitDirect,
                    ),
                    child: LiquidGlassBlendGroup(
                      blend: blend,

                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RawGlass(
                            shape: LiquidOval(),
                            child: SizedBox.square(dimension: 100),
                          ),
                          RawGlass(
                            shape: LiquidRoundedRectangle(
                              radius: 20,
                            ),
                            child: SizedBox.square(dimension: 100),
                          ),
                          RawGlass(
                            shape: LiquidRoundedSuperellipse(
                              radius: 20,
                            ),
                            child: SizedBox.square(dimension: 100),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

      goldenTest(
        'per-shape appearance follows merged geometry',
        skip: skipGoldenTests,
        fileName: 'per_shape_appearance_blending',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            GoldenTestScenario(
              name: 'white to blue union',
              child: _appearanceBlendScene(),
            ),
            GoldenTestScenario(
              name: 'separated colors',
              child: _appearanceBlendScene(separated: true),
            ),
            GoldenTestScenario(
              name: 'three contributor junction',
              child: _appearanceBlendScene(threeShapes: true),
            ),
            GoldenTestScenario(
              name: 'half and zero visibility',
              child: _appearanceBlendScene(visibilityProbe: true),
            ),
            GoldenTestScenario(
              name: 'transparent toolbar tint to red',
              child: _transparentTintBlendScene(),
            ),
          ],
        ),
      );
    });

    group('transforms', () {
      goldenTest(
        'keeps composed blur sampling aligned away from the surface origin',
        skip: skipGoldenTests,
        fileName: 'liquid_glass_composed_filter_coordinates',
        pumpBeforeTest: _pumpAtDpr2,
        builder: () => GoldenTestGroup(
          scenarioConstraints: BoxConstraints.tight(const Size(900, 600)),
          children: [
            GoldenTestScenario(
              name: 'translated high-distortion glass with blur',
              child: _coordinateRegressionScene(),
            ),
          ],
        ),
      );

      goldenTest(
        'keeps stretched blend-group geometry aligned at DPR 2',
        skip: skipGoldenTests,
        fileName: 'liquid_glass_blend_group_stretch_dpr2',
        pumpBeforeTest: _pumpAtDpr2,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            GoldenTestScenario(
              name: 'non-uniform stretch and rotation are applied once',
              child: buildWithGridPaper(
                RawGlassLayer(
                  settings: settingsWithoutLighting.copyWith(
                    refractionHeight: 18,
                  ),
                  defaultAppearance: GlassAppearance(
                    tint: Colors.cyan.withValues(alpha: .25),
                    colorModel: unlitDirect,
                  ),
                  child: LiquidGlassBlendGroup(
                    child: Center(
                      child: Transform(
                        alignment: Alignment.center,
                        transform: stretchedBy(
                          const Offset(70, 0),
                          const Size(220, 140),
                        ),
                        child: Transform.rotate(
                          angle: .3,
                          child: RawGlass(
                            shape: const LiquidRoundedRectangle(
                              radius: 28,
                            ),
                            child: Container(
                              width: 220,
                              height: 140,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.red,
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(28),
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
      );

      goldenTest(
        'keeps optical displacement in logical pixels at DPR 2',
        skip: skipGoldenTests,
        fileName: 'liquid_glass_optics_dpr2',
        pumpBeforeTest: _pumpAtDpr2,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            GoldenTestScenario(
              name: 'refraction and dispersion retain their logical strength',
              child: _dprOpticsRegressionScene(),
            ),
          ],
        ),
      );

      goldenTest(
        'keeps the effect aligned with scaled content at DPR 2',
        skip: skipGoldenTests,
        fileName: 'liquid_glass_transform_dpr2',
        pumpBeforeTest: _pumpAtDpr2,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            GoldenTestScenario(
              name: 'scaled content and matte share logical coordinates',
              child: buildWithGridPaper(
                Transform.scale(
                  scale: 1.45,
                  child: RawGlassLayer(
                    settings: settingsWithoutLighting.copyWith(
                      refractionHeight: 18,
                    ),
                    defaultAppearance: GlassAppearance(
                      tint: Colors.cyan.withValues(alpha: .25),
                      colorModel: unlitDirect,
                    ),
                    child: RawGlass(
                      shape: const LiquidRoundedRectangle(radius: 28),
                      child: Container(
                        width: 220,
                        height: 140,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.red, width: 3),
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

      goldenTest(
        'keeps geometry aligned through affine and clipped transforms',
        skip: skipGoldenTests,
        fileName: 'liquid_glass_transform_matrix',
        pumpBeforeTest: pumpOnce,
        builder: () => GoldenTestGroup(
          scenarioConstraints: testScenarioConstraints,
          children: [
            GoldenTestScenario(
              name: 'translated',
              child: buildWithGridPaper(
                Transform.translate(
                  offset: const Offset(90, -55),
                  child: _transformGlass(),
                ),
              ),
            ),
            GoldenTestScenario(
              name: 'non-uniform scale',
              child: buildWithGridPaper(
                Transform.scale(
                  scaleX: 1.55,
                  scaleY: .65,
                  child: _transformGlass(),
                ),
              ),
            ),
            GoldenTestScenario(
              name: 'rotation',
              child: buildWithGridPaper(
                Transform.rotate(angle: .55, child: _transformGlass()),
              ),
            ),
            GoldenTestScenario(
              name: 'nested affine transform',
              child: buildWithGridPaper(
                Transform.translate(
                  offset: const Offset(-70, 45),
                  child: Transform.rotate(
                    angle: -.35,
                    child: Transform.scale(
                      scaleX: .75,
                      scaleY: 1.3,
                      child: _transformGlass(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

      for (final grouped in [false, true]) {
        testWidgets(
          'layer-owned shadow paint bounds retain the Gaussian tail '
          '(grouped=$grouped)',
          (tester) async {
            // Direct glass draws nothing past its edge, so the bucket of
            // its filter stays inside the shadow's tail.
            const glass = RawGlass(
              appearance: appearanceWithoutLighting,
              shadows: [
                ShapeShadow(
                  offset: Offset(0, 4),
                  blurRadius: 12,
                  spreadRadius: -1,
                ),
              ],
              shape: LiquidOval(),
              child: SizedBox.square(dimension: 100),
            );
            await tester.pumpWidget(
              MaterialApp(
                home: Center(
                  child: RawGlassLayer(
                    settings: settingsWithoutLighting,
                    defaultAppearance: appearanceWithoutLighting,
                    child: grouped
                        ? const LiquidGlassBlendGroup(blend: 0, child: glass)
                        : glass,
                  ),
                ),
              ),
            );
            await tester.pump();

            final renderObject = tester.allRenderObjects
                .whereType<RenderLiquidGlassLayer>()
                .where((renderObject) => renderObject.paintBounds != Rect.zero)
                .last;
            final support = Shadow.convertRadiusToSigma(12) * 2.885 - 1;
            expect(
              renderObject.paintBounds,
              rectMoreOrLessEquals(
                Rect.fromLTRB(
                  -support,
                  4 - support,
                  100 + support,
                  104 + support,
                ),
                epsilon: 0.01,
              ),
            );
            final filterBounds = renderObject.debugFilterBounds!;
            expect(
              filterBounds.left,
              greaterThan(renderObject.paintBounds.left),
            );
            expect(filterBounds.top, greaterThan(renderObject.paintBounds.top));
            expect(
              filterBounds.right,
              lessThan(renderObject.paintBounds.right),
            );
            expect(
              filterBounds.bottom,
              lessThan(renderObject.paintBounds.bottom),
            );
          },
          skip: skipProperGlassTests,
        );
      }

      testWidgets(
        'updates layer paint bounds when an ancestor moves',
        (
          tester,
        ) async {
          final offset = ValueNotifier(Offset.zero);
          addTearDown(offset.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: ValueListenableBuilder<Offset>(
                valueListenable: offset,
                builder: (_, value, __) => Transform.translate(
                  offset: value,
                  child: _transformGlass(),
                ),
              ),
            ),
          );
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .where((renderObject) => renderObject.paintBounds != Rect.zero)
              .last;
          final initialBounds = MatrixUtils.transformRect(
            renderObject.getTransformTo(null),
            renderObject.paintBounds,
          );

          offset.value = const Offset(80, 45);
          await tester.pump();
          await tester.pump();
          final movedBounds = MatrixUtils.transformRect(
            renderObject.getTransformTo(null),
            renderObject.paintBounds,
          );

          expect(
            movedBounds.topLeft - initialBounds.topLeft,
            const Offset(80, 45),
          );
          expect(movedBounds.size, initialBounds.size);
        },
        skip: skipProperGlassTests,
      );

      testWidgets(
        'reuses geometry when the complete layer moves',
        (tester) async {
          final offset = ValueNotifier(Offset.zero);
          addTearDown(offset.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: ValueListenableBuilder<Offset>(
                valueListenable: offset,
                builder: (_, value, __) => Transform.translate(
                  offset: value,
                  child: _transformGlass(),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .last;
          final renderer = renderObject.gpuGeometryRenderer;
          final initialRenderCount = renderer.debugRenderCount;
          final initialPaintCount = renderObject.debugPaintCount;
          final geometry = tester.allRenderObjects
              .whereType<RenderLiquidGlassGeometry>()
              .last;
          expect(geometry.geometryState, LiquidGlassGeometryState.updated);

          offset.value = const Offset(80, 45);
          await tester.pump();
          await tester.pump();

          expect(renderer.debugRenderCount, initialRenderCount);
          expect(renderObject.debugPaintCount, initialPaintCount);
          expect(geometry.geometryState, LiquidGlassGeometryState.updated);
        },
        skip: skipProperGlassTests,
      );

      testWidgets(
        'reuses geometry when every shape moves uniformly inside the layer',
        (tester) async {
          final offset = ValueNotifier(Offset.zero);
          addTearDown(offset.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: ValueListenableBuilder<Offset>(
                valueListenable: offset,
                builder: (_, value, __) => RawGlassLayer(
                  settings: settingsWithoutLighting.copyWith(
                    refractionHeight: 18,
                  ),
                  defaultAppearance: GlassAppearance(
                    tint: Colors.cyan.withValues(alpha: .25),
                    colorModel: unlitDirect,
                  ),
                  child: Transform.translate(
                    offset: value,
                    child: const RawGlass(
                      shape: LiquidRoundedRectangle(radius: 28),
                      child: SizedBox(width: 240, height: 150),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .last;
          final renderer = renderObject.gpuGeometryRenderer;
          final initialRenderCount = renderer.debugRenderCount;
          final initialBufferBounds = renderObject.debugBufferBounds;

          offset.value = const Offset(80, 45);
          await tester.pump();
          await tester.pump();

          expect(renderer.debugRenderCount, initialRenderCount);
          expect(
            renderObject.debugBufferBounds.topLeft -
                initialBufferBounds.topLeft,
            const Offset(80, 45),
          );
        },
        skip: skipProperGlassTests,
      );

      testWidgets(
        'rebuilds geometry when shapes move relative to each other',
        (tester) async {
          final offset = ValueNotifier(Offset.zero);
          addTearDown(offset.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: RawGlassLayer(
                settings: settingsWithoutLighting.copyWith(
                  refractionHeight: 18,
                ),
                defaultAppearance: appearanceWithoutLighting,
                child: Stack(
                  children: [
                    ValueListenableBuilder<Offset>(
                      valueListenable: offset,
                      builder: (_, value, __) => Transform.translate(
                        offset: value,
                        child: const RawGlass(
                          shape: LiquidRoundedRectangle(radius: 28),
                          child: SizedBox(width: 120, height: 80),
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 160,
                      child: RawGlass(
                        shape: LiquidRoundedRectangle(radius: 28),
                        child: SizedBox(width: 120, height: 80),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .last;
          final renderer = renderObject.gpuGeometryRenderer;
          final initialRenderCount = renderer.debugRenderCount;

          offset.value = const Offset(20, 0);
          await tester.pump();
          await tester.pump();

          expect(renderer.debugRenderCount, greaterThan(initialRenderCount));
        },
        skip: skipProperGlassTests,
      );

      testWidgets(
        'reuses uniform material geometry until optical geometry changes',
        (tester) async {
          final settings = ValueNotifier(
            settingsWithoutLighting.copyWith(refractionHeight: 18),
          );
          final appearance = ValueNotifier(appearanceWithoutLighting);
          addTearDown(settings.dispose);
          addTearDown(appearance.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: ListenableBuilder(
                listenable: Listenable.merge([settings, appearance]),
                builder: (_, __) => RawGlassLayer(
                  settings: settings.value,
                  defaultAppearance: appearance.value,
                  child: const RawGlass(
                    shape: LiquidRoundedRectangle(radius: 28),
                    child: SizedBox(width: 240, height: 150),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .last;
          final initialRenderCount = renderObject.debugEncodeCount;

          appearance.value = appearance.value.copyWith(tint: Colors.cyan);
          await tester.pump();
          expect(renderObject.debugEncodeCount, initialRenderCount);

          settings.value = settings.value.copyWith(
            lens: const LiquidGlassLens(shrink: .2),
          );
          await tester.pump();
          expect(
            renderObject.debugEncodeCount,
            initialRenderCount,
            reason: 'backdrop scaling belongs to the final material pass',
          );

          settings.value = settings.value.copyWith(refractionHeight: 24);
          await tester.pump();
          expect(
            renderObject.debugEncodeCount,
            greaterThan(initialRenderCount),
            reason: 'a deeper refraction asks for geometry farther in',
          );
        },
        skip: skipProperGlassTests,
      );

      testWidgets(
        'a rising refraction encodes its geometry a few times, not each frame',
        (tester) async {
          final settings = ValueNotifier(
            settingsWithoutLighting.copyWith(refractionHeight: 10),
          );
          addTearDown(settings.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: ValueListenableBuilder(
                valueListenable: settings,
                builder: (_, value, __) => RawGlassLayer(
                  settings: value,
                  child: const Row(
                    children: [
                      LiquidGlassBlendGroup(
                        child: Row(
                          children: [
                            RawGlass(
                              shape: LiquidRoundedRectangle(radius: 28),
                              child: SizedBox(width: 100, height: 80),
                            ),
                            RawGlass(
                              shape: LiquidRoundedRectangle(radius: 28),
                              child: SizedBox(width: 100, height: 80),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 40),
                      RawGlass(
                        shape: LiquidOval(),
                        child: SizedBox.square(dimension: 80),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .last;
          final initialRenderCount = renderObject.debugEncodeCount;

          for (var frame = 1; frame <= 30; frame++) {
            settings.value = settings.value.copyWith(
              refractionHeight: 10.0 + frame,
              refractionAmount: 20.0 + frame,
            );
            await tester.pump();
          }
          expect(
            renderObject.debugEncodeCount - initialRenderCount,
            inInclusiveRange(1, 4),
            reason: 'the reach asked of the geometry grows in steps of 1.5',
          );
        },
        skip: skipProperGlassTests,
      );

      testWidgets(
        'rebuilds grouped atlas only when visibility crosses zero',
        (tester) async {
          final visibility = ValueNotifier<double>(1);
          addTearDown(visibility.dispose);

          await tester.pumpWidget(
            MaterialApp(
              home: RawGlassLayer(
                settings: settingsWithoutLighting.copyWith(
                  refractionHeight: 18,
                ),
                defaultAppearance: appearanceWithoutLighting,
                child: LiquidGlassBlendGroup(
                  child: Row(
                    children: [
                      ValueListenableBuilder<double>(
                        valueListenable: visibility,
                        builder: (_, value, __) => RawGlass(
                          appearance: GlassAppearance(
                            tint: Colors.cyan,
                            visibility: value,
                            colorModel: unlitDirect,
                          ),
                          shape: const LiquidRoundedRectangle(radius: 20),
                          child: const SizedBox(width: 100, height: 80),
                        ),
                      ),
                      const RawGlass(
                        appearance: GlassAppearance(
                          tint: Colors.orange,
                          colorModel: unlitDirect,
                        ),
                        shape: LiquidRoundedRectangle(radius: 20),
                        child: SizedBox(width: 100, height: 80),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final renderObject = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .last;
          final initialRenderCount = renderObject.debugEncodeCount;

          visibility.value = .5;
          await tester.pump();
          expect(
            renderObject.debugEncodeCount,
            initialRenderCount + 1,
            reason: 'the first response difference selects the full map',
          );

          visibility.value = 0;
          await tester.pump();
          expect(
            renderObject.debugEncodeCount,
            initialRenderCount + 2,
            reason: 'the hidden shape leaves; one shape needs no map',
          );
        },
        skip: skipProperGlassTests,
      );
    });
  });
}

Future<void> _pumpAtDpr2(WidgetTester tester) async {
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  await pumpNTimes(2)(tester);
}

/// A 120x80 continuous-corner rect blended with [second], [gap] logical
/// pixels apart (negative overlaps), on clear glass so blur cannot mask the
/// seam.
Widget _blendPairScene({
  required double gap,
  required LiquidShape second,
  required Size secondSize,
}) {
  const firstSize = Size(120, 80);
  const center = Offset(180, 100);
  final width = firstSize.width + gap + secondSize.width;
  final left = center.dx - width / 2;
  return buildWithGridPaper(
    RawGlassLayer(
      settings: const GlassOptics(blur: 0),
      defaultAppearance: GlassAppearance(
        colorModel: const GlassColorModel.direct(
          brightness: Brightness.light,
        ),
        tint: Colors.blue.withValues(alpha: 0.25),
      ),
      child: LiquidGlassBlendGroup(
        blend: 40,
        child: Stack(
          children: [
            Positioned(
              left: left,
              top: center.dy - firstSize.height / 2,
              child: RawGlass(
                shape: const LiquidRoundedSuperellipse(radius: 18),
                child: SizedBox.fromSize(size: firstSize),
              ),
            ),
            Positioned(
              left: left + firstSize.width + gap,
              top: center.dy - secondSize.height / 2,
              child: RawGlass(
                shape: second,
                child: SizedBox.fromSize(size: secondSize),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _appearanceBlendScene({
  bool separated = false,
  bool threeShapes = false,
  bool visibilityProbe = false,
}) {
  const white = GlassAppearance(
    tint: Color(0x70FFFFFF),
    colorModel: GlassColorModel.direct(
      brightness: Brightness.light,
      saturation: .9,
      transmissionGamma: .92,
      vibrancy: .1,
    ),
  );
  const blue = GlassAppearance(
    tint: Color(0xA02870FF),
    colorModel: GlassColorModel.direct(
      brightness: Brightness.light,
      saturation: 1.8,
      transmissionGamma: .72,
      vibrancy: .3,
    ),
  );
  const coral = GlassAppearance(
    tint: Color(0xA0FF6048),
    colorModel: GlassColorModel.direct(
      brightness: Brightness.light,
      saturation: 1.35,
      transmissionGamma: .82,
      vibrancy: .2,
    ),
  );

  return buildWithGridPaper(
    RawGlassLayer(
      settings: const GlassOptics.ios27Regular(
        blur: 0,
      ),
      defaultAppearance: white,
      child: LiquidGlassBlendGroup(
        blend: 44,
        child: Stack(
          children: [
            const Positioned(
              left: 56,
              top: 168,
              child: RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 54),
                child: SizedBox(width: 190, height: 120),
              ),
            ),
            Positioned(
              left: separated ? 274 : 196,
              top: 168,
              child: RawGlass(
                appearance: visibilityProbe
                    ? blue.copyWith(visibility: .5)
                    : blue,
                shape: const LiquidRoundedSuperellipse(radius: 54),
                child: const SizedBox(width: 190, height: 120),
              ),
            ),
            if (threeShapes || visibilityProbe)
              Positioned(
                left: 148,
                top: 250,
                child: RawGlass(
                  appearance: visibilityProbe
                      ? coral.copyWith(visibility: 0)
                      : coral,
                  shape: const LiquidOval(),
                  child: const SizedBox(width: 190, height: 120),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Widget _transparentTintBlendScene() {
  const toolbar = GlassAppearance.ios27Regular(
    brightness: Brightness.light,
  );
  const red = GlassAppearance.ios27Regular(
    brightness: Brightness.light,
    tint: Color(0xA0FF3B30),
  );
  return buildWithGridPaper(
    const RawGlassLayer(
      settings: GlassOptics.ios27Regular(
        blur: 0,
      ),
      defaultAppearance: toolbar,
      child: LiquidGlassBlendGroup(
        blend: 44,
        child: Stack(
          children: [
            Positioned(
              left: 56,
              top: 168,
              child: RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 54),
                child: SizedBox(width: 190, height: 120),
              ),
            ),
            Positioned(
              left: 196,
              top: 168,
              child: RawGlass(
                appearance: red,
                shape: LiquidRoundedSuperellipse(radius: 54),
                child: SizedBox(width: 190, height: 120),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _transformGlass() => RawGlassLayer(
  settings: settingsWithoutLighting.copyWith(
    refractionHeight: 18,
  ),
  defaultAppearance: GlassAppearance(
    tint: Colors.cyan.withValues(alpha: .25),
    colorModel: unlitDirect,
  ),
  child: const RawGlass(
    shape: LiquidRoundedRectangle(radius: 28),
    child: SizedBox(width: 240, height: 150),
  ),
);

Widget _dprOpticsRegressionScene() => Directionality(
  textDirection: TextDirection.ltr,
  child: DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Colors.black,
          Colors.white,
          Colors.red,
          Colors.green,
          Colors.blue,
          Colors.white,
          Colors.black,
        ],
      ),
    ),
    child: Center(
      child: RawGlassLayer(
        settings: settingsWithoutLighting.copyWith(
          refractionHeight: 24,
          refractionAmount: 64,
          lens: const LiquidGlassLens(dispersion: .5),
        ),
        defaultAppearance: const GlassAppearance(colorModel: unlitDirect),
        child: const RawGlass(
          shape: LiquidRoundedSuperellipse(radius: 80),
          child: SizedBox(width: 400, height: 220),
        ),
      ),
    ),
  ),
);

Widget _coordinateRegressionScene() => Stack(
  children: [
    const SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xffff595e),
              Color(0xff8ac926),
              Color(0xff1982c4),
              Color(0xffc77dff),
              Color(0xffffca3a),
            ],
          ),
        ),
      ),
    ),
    const Positioned.fill(
      child: GridPaper(
        color: Colors.black,
        interval: 40,
        subdivisions: 1,
      ),
    ),
    Positioned(
      left: 390,
      top: 250,
      child: RawGlassLayer(
        settings: settingsWithoutLighting.copyWith(
          blur: 5,
          refractionHeight: 60,
        ),
        defaultAppearance: GlassAppearance(
          tint: Colors.white.withValues(alpha: .08),
          colorModel: unlitDirect,
        ),
        child: const RawGlass(
          shape: LiquidRoundedRectangle(radius: 48),
          child: SizedBox(width: 390, height: 220),
        ),
      ),
    ),
  ],
);
