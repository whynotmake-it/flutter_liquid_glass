import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  final binding = SubmittedSceneBinding()
    ..captureWidth = 400
    ..captureHeight = 320;
  for (final fake in [true, false]) {
    for (final materials in [false, true]) {
      testWidgets(
        'expanding pill preserves submitted button '
        'fake=$fake materials=$materials',
        (tester) async {
          tester.view
            ..physicalSize = const Size(400, 320)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          var height = 60.0;
          late StateSetter update;
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              home: Scaffold(
                body: Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: Colors.white),
                    ),
                    const Positioned.fill(
                      child: GridPaper(color: Colors.black),
                    ),
                    RawGlassLayer(
                      fake: fake,
                      settings: settingsWithoutLighting,
                      defaultAppearance: appearanceWithoutLighting,
                      child: StatefulBuilder(
                        builder: (context, setState) {
                          update = setState;
                          return LiquidGlassBlendGroup(
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 30,
                                  bottom: 30,
                                  child: RawGlass(
                                    appearance: materials
                                        ? const GlassAppearance(
                                            tint: Color(0x40FF0000),
                                            colorModel: GlassColorModel.direct(
                                              brightness: Brightness.light,
                                              saturation: 1.2,
                                            ),
                                          )
                                        : const GlassAppearance(
                                            colorModel: unlitDirect,
                                          ),
                                    shape: const LiquidRoundedRectangle(
                                      radius: 30,
                                    ),
                                    child: SizedBox(width: 200, height: height),
                                  ),
                                ),
                                Positioned(
                                  right: 50,
                                  bottom: 30,
                                  child: RawGlass(
                                    appearance: materials
                                        ? const GlassAppearance(
                                            tint: Color(0x400000FF),
                                            colorModel: GlassColorModel.direct(
                                              brightness: Brightness.light,
                                              saturation: 0.8,
                                            ),
                                          )
                                        : const GlassAppearance(
                                            colorModel: unlitDirect,
                                          ),
                                    shape: const LiquidOval(),
                                    child: const SizedBox.square(dimension: 60),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          if (!fake) {
            for (var frame = 0; frame < 60; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
              if (tester.allRenderObjects
                  .whereType<RenderLiquidGlassLayer>()
                  .isNotEmpty) {
                break;
              }
            }
            expect(
              tester.allRenderObjects.whereType<RenderLiquidGlassLayer>(),
              isNotEmpty,
            );
          }
          binding
            ..captureNextScene = true
            ..scheduleFrame();
          await tester.pump();
          final reference = await tester.runAsync(() => binding.captured!);
          final expected = await tester.runAsync(reference!.toByteData);
          if (!fake && !materials) {
            await expectMacOSGolden(
              reference,
              'goldens/expanding_blend_submitted.png',
            );
          }
          reference.dispose();
          final builder = ui.SceneBuilder()
            ..addRetained(binding.renderViews.single.debugLayer!.engineLayer!);
          final pending = builder.build();
          final renderer = tester.allRenderObjects
              .whereType<RenderLiquidGlassLayer>()
              .firstOrNull;
          final oldCount = renderer?.gpuGeometryRenderer.debugRenderCount;
          update(() => height = 140);
          await tester.pump(const Duration(milliseconds: 16));
          if (!fake) {
            expect(
              renderer!.gpuGeometryRenderer.debugRenderCount,
              greaterThan(oldCount!),
            );
          }
          final image = await tester.runAsync(() => pending.toImage(400, 320));
          final actual = await tester.runAsync(image!.toByteData);
          image.dispose();
          pending.dispose();
          var changed = 0;
          for (var y = 220; y < 310; y++) {
            for (var x = 280; x < 370; x++) {
              final offset = (y * 400 + x) * 4;
              if (actual!.getUint32(offset) != expected!.getUint32(offset)) {
                changed++;
              }
            }
          }
          expect(
            changed,
            0,
            reason:
                'Expanding the left pill in the next frame must not mutate '
                'the stationary button in an already submitted frame.',
          );
        },
        skip: !fake && skipProperGlassTests,
        tags: 'golden',
      );
    }
  }
}
