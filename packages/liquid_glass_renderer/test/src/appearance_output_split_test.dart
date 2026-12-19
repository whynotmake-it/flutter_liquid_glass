import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/render_liquid_glass_geometry.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'gpu_test_helpers.dart';
import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  runAppearanceOutputSplitTests(SubmittedSceneBinding());
}

/// Shared host/device workload; the device binding must capture submitted scenes.
void runAppearanceOutputSplitTests(TestWidgetsFlutterBinding binding) {
  final sceneCapture = (binding as SubmittedSceneCapture)
    ..captureWidth = 240
    ..captureHeight = 180;
  for (final (copies, retained) in [
    (false, false),
    (false, true),
    (true, false),
    (true, true),
  ]) {
    for (final fractional in [false, true]) {
      testWidgets(
        fractional
            ? 'a look change after a fractional move draws the atlas a full '
                  'build draws (copies=$copies, retained=$retained)'
            : 'a change draws the atlas again only where the geometry or a '
                  'look changed, as a full build draws it '
                  '(copies=$copies, retained=$retained)',
        (tester) async {
          debugLiquidGlassReadsCopies = copies;
          // A read that holds still moves to an image the next frame, which
          // draws a level apart from the read of the scene (NEAR): every frame
          // compared here reads the scene.
          debugGlassPolicy = const PlanPolicy(imagePasses: 10000000);
          useView(tester, const Size(240, 180));
          const initialLooks = [
            GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
              tint: Color(0x303080FF),
            ),
            GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
              tint: Color(0xC0FF8030),
            ),
            GlassAppearance(
              colorModel: GlassColorModel.direct(
                brightness: Brightness.light,
              ),
              tint: Color(0x7040CC70),
            ),
          ];
          var appearances = initialLooks;
          var translation = 0.0;
          var relativeMotion = 0.0;
          var reverse = false;
          final update = ValueNotifier<int>(0);
          addTearDown(update.dispose);

          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  const Positioned.fill(child: ColoredBox(color: Colors.white)),
                  const Positioned.fill(child: GridPaper(color: Colors.black)),
                  RawGlassLayer(
                    settings: const GlassOptics(
                      blur: 3,
                    ),
                    child: ValueListenableBuilder<int>(
                      valueListenable: update,
                      builder: (_, __, ___) => RepaintBoundary(
                        child: Transform.translate(
                          offset: Offset(translation, 0),
                          child: LiquidGlassBlendGroup(
                            blend: 24,
                            child: Stack(
                              children: [
                                for (final i
                                    in (reverse ? [2, 1, 0] : [0, 1, 2]))
                                  Positioned(
                                    key: ValueKey(i),
                                    left: [
                                      40.0,
                                      100.0,
                                      70.0 + relativeMotion,
                                    ][i],
                                    top: [35.0, 35.0, 75.0][i],
                                    child: RawGlass(
                                      appearance: appearances[i],
                                      shape: const LiquidOval(),
                                      child: const SizedBox.square(
                                        dimension: 80,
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
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();
          final layer = glassLayerOf(tester);
          final renderer = layer.gpuGeometryRenderer;

          List<int> revisions() => [
            for (final geometry
                in tester.allRenderObjects
                    .whereType<RenderLiquidGlassGeometry>())
              if (geometry.geometry != null) geometry.geometry!.revision,
          ];

          Future<Uint8List> atlasBytes() async {
            final image = layer.debugPageImage!;
            final atlas = (await tester.runAsync(
              () => AtlasTexels.read(image),
            ))!;
            final bounds = layer.debugBufferBounds;
            return Float32List.fromList([
              for (var y = 0; y < bounds.height.round(); y++)
                for (var x = 0; x < bounds.width.round(); x++)
                  ...switch (atlas.pixel(x, y)) {
                    (final a, final b, final c, final d) => [a, b, c, d],
                  },
            ]).buffer.asUint8List();
          }

          Future<Uint8List?> lookBytes() async {
            if (!layer.debugUsesShapeAppearances) return null;
            final atlas = (await tester.runAsync(
              () => AtlasTexels.read(
                layer.debugPageImage!,
                layer.debugAtlasPlace,
              ),
            ))!;
            final bounds = layer.debugBufferBounds;
            final values = <double>[];
            for (final image in layer.debugLookImages) {
              final look = (await tester.runAsync(
                () => AtlasTexels.read(image),
              ))!;
              for (var y = 0; y < bounds.height.round(); y++) {
                for (var x = 0; x < bounds.width.round(); x++) {
                  final (r, g, b, a) = atlas.lookAt(look, x, y);
                  values.addAll([r, g, b, a]);
                }
              }
            }
            return Float32List.fromList(values).buffer.asUint8List();
          }

          Future<void> check(
            String name,
            void Function() change, {
            bool geometryChanged = false,
            bool uniform = false,
            bool appearanceChanged = true,
          }) async {
            final oldMatte = renderer.debugPageTexture;
            final oldImage = layer.debugPageImage;
            final oldRevisions = revisions();
            final before = await atlasBytes();
            final passes = FlutterGpuGeometryRenderer.debugDeferredPassCount;
            final paints = layer.debugPaintCount;
            change();
            update.value++;
            if (!retained) layer.markNeedsPaint();
            final scene = await sceneCapture.nextFrameBytes(tester);
            final count =
                FlutterGpuGeometryRenderer.debugDeferredPassCount - passes;
            final redrawn = geometryChanged || (!uniform && appearanceChanged);
            expect(count, redrawn ? 1 : 0, reason: name);
            if (retained && !geometryChanged) {
              expect(
                layer.debugPaintCount,
                paints,
                reason: '$name retained path',
              );
            }
            if (!geometryChanged) {
              expect(
                revisions(),
                oldRevisions,
                reason: '$name geometry revision',
              );
            }
            if (redrawn) {
              expect(
                renderer.debugPageTexture,
                isNot(same(oldMatte)),
                reason: name,
              );
            } else {
              expect(renderer.debugPageTexture, same(oldMatte), reason: name);
              expect(layer.debugPageImage, same(oldImage), reason: name);
              expect(
                await atlasBytes(),
                before,
                reason: '$name unchanged atlas',
              );
            }
            final atlas = await atlasBytes();
            final looks = await lookBytes();
            layer
              ..needsGeometryUpdate = true
              ..markNeedsPaint();
            final reference = await sceneCapture.nextFrameBytes(tester);
            // An atlas kept for glass that now looks alike still holds the ring
            // tiles its looks needed, where a full encode reads deep constants.
            if (redrawn) {
              expect(
                await atlasBytes(),
                atlas,
                reason: '$name full atlas reference',
              );
              expect(await lookBytes(), looks, reason: '$name look reference');
            }
            expect(scene, reference, reason: '$name submitted filter snapshot');
          }

          if (!fractional) {
            await check('unequal-alpha tint / three-way junction', () {
              appearances = [
                const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  tint: Color(0x906030FF),
                ),
                ...appearances.skip(1),
              ];
            });
            await check('tint to general', () {
              appearances = [
                const GlassAppearance(
                  tint: Color(0x906030FF),
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    saturation: 0.4,
                  ),
                ),
                ...appearances.skip(1),
              ];
            });
            await check('general appearance', () {
              appearances = [
                const GlassAppearance(
                  tint: Color(0x906030FF),
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    saturation: 1.6,
                  ),
                ),
                ...appearances.skip(1),
              ];
            });
            await check('general to tint', () {
              appearances = [
                const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  tint: Color(0x906030FF),
                ),
                ...appearances.skip(1),
              ];
            });
            await check('mixed to uniform', () {
              appearances = List.filled(
                3,
                const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                ),
              );
            }, uniform: true);
            await check('uniform to mixed', () {
              appearances = [
                const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  tint: Color(0xA0FF3050),
                ),
                ...appearances.skip(1),
              ];
            });
            await check(
              'zero crossing removes contributor',
              () {
                appearances = [
                  const GlassAppearance(
                    colorModel: GlassColorModel.direct(
                      brightness: Brightness.light,
                    ),
                    visibility: 0,
                  ),
                  ...appearances.skip(1),
                ];
              },
              geometryChanged: true,
              uniform: true,
            );
            expect(layer.debugUsesShapeAppearances, isFalse);
            await check('restore contributor', () {
              appearances = [
                const GlassAppearance(
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                  ),
                  tint: Color(0xA0FF3050),
                ),
                ...appearances.skip(1),
              ];
            }, geometryChanged: true);
            await check(
              'relative motion',
              () {
                relativeMotion = 4;
              },
              geometryChanged: true,
              appearanceChanged: false,
            );
            await check(
              'group order',
              () {
                reverse = true;
              },
              geometryChanged: true,
              appearanceChanged: false,
            );
            await check(
              'uniform translation',
              () {
                translation = 8;
              },
              appearanceChanged: false,
            );
            await check('appearance after translation', () {
              appearances = [
                const GlassAppearance(
                  tint: Color(0x60FF8030),
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    vibrancy: 0.3,
                  ),
                ),
                ...appearances.skip(1),
              ];
            });
          } else {
            for (final general in [false, true]) {
              for (final simultaneous in [false, true]) {
                translation = 0;
                appearances = initialLooks;
                update.value++;
                layer
                  ..needsGeometryUpdate = true
                  ..markNeedsPaint();
                await sceneCapture.nextFrameBytes(tester);
                final bounds = layer.debugBufferBounds;
                final cpuRevisions = revisions();
                final paints = layer.debugPaintCount;
                const delta = Offset(
                  0.25,
                  0,
                ); // DPR 1: a quarter physical pixel.

                translation = delta.dx;
                if (!simultaneous) {
                  final passes =
                      FlutterGpuGeometryRenderer.debugDeferredPassCount;
                  update.value++;
                  if (!retained) layer.markNeedsPaint();
                  await sceneCapture.nextFrameBytes(tester);
                  expect(
                    FlutterGpuGeometryRenderer.debugDeferredPassCount,
                    passes,
                  );
                  // The retained path can carry this motion in its effect layer
                  // until the appearance refresh commits the translated inputs.
                  if (!retained) {
                    expect(layer.debugBufferBounds, bounds.shift(delta));
                  }
                }
                appearances = [
                  GlassAppearance(
                    tint: const Color(0x906030FF),
                    colorModel: GlassColorModel.direct(
                      brightness: Brightness.light,
                      saturation: general ? 0.4 : 1,
                    ),
                  ),
                  ...appearances.skip(1),
                ];
                final passes =
                    FlutterGpuGeometryRenderer.debugDeferredPassCount;
                update.value++;
                if (!retained) layer.markNeedsPaint();
                final scene = await sceneCapture.nextFrameBytes(tester);
                expect(
                  FlutterGpuGeometryRenderer.debugDeferredPassCount - passes,
                  1,
                );
                expect(revisions(), cpuRevisions);
                if (retained) expect(layer.debugPaintCount, paints);

                layer
                  ..needsGeometryUpdate = true
                  ..markNeedsPaint();
                final reference = await sceneCapture.nextFrameBytes(tester);
                expect(
                  scene,
                  reference,
                  reason:
                      'a look change after a fractional move draws the atlas a '
                      'full build draws',
                );
              }
            }
          }
        },
        skip: skipProperGlassTests,
        tags: copies ? 'composer' : null,
      );
    }
  }
}
