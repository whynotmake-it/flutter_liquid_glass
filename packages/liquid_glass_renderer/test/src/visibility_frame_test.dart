@Tags(['macos_pixels'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

void main() {
  runVisibilityFrameTests(SubmittedSceneBinding());
}

/// Shared host/device workload; the device binding must capture submitted
/// scenes (see [SubmittedSceneCapture]).
void runVisibilityFrameTests(TestWidgetsFlutterBinding testBinding) {
  final binding = (testBinding as SubmittedSceneCapture)
    ..captureWidth = 240
    ..captureHeight = 160;
  for (final grouped in [false, true]) {
    for (final change in _Change.values) {
      testWidgets(
        '${change.label} draws what the same glass built anew draws '
        '(grouped=$grouped)',
        (tester) async {
          // Until their programs load, copies blur without levels
          // or fill; the frames compared here have to draw alike.
          await tester.runAsync(precacheLiquidGlass);
          useView(tester, const Size(240, 160));
          final progress = ValueNotifier<double>(1);
          addTearDown(progress.dispose);

          Widget buildScene({
            required bool fresh,
            bool includeGlass = true,
          }) => MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: Colors.white)),
                const Positioned.fill(child: GridPaper(color: Colors.black)),
                if (includeGlass)
                  RawGlassLayer(
                    key: ValueKey(fresh),
                    settings: const GlassOptics(
                      blur: 8,
                    ),
                    child: ValueListenableBuilder<double>(
                      valueListenable: progress,
                      builder: (_, value, __) {
                        Widget shape(GlassAppearance appearance) => RawGlass(
                          appearance: appearance,
                          shape: const LiquidOval(),
                          child: const SizedBox.square(dimension: 80),
                        );
                        final first = GlassAppearance(
                          tint: change == _Change.tint
                              ? Color.lerp(Colors.blue, Colors.red, value)!
                              : const Color(0x604080FF),
                          colorModel: GlassColorModel.direct(
                            brightness: Brightness.light,
                            saturation: change == _Change.saturation
                                ? 1 + value
                                : 1,
                          ),
                        );
                        final children = Stack(
                          children: [
                            Positioned(left: 35, top: 40, child: shape(first)),
                            Positioned(
                              left: 105,
                              top: 40,
                              child: shape(
                                change == _Change.visibility
                                    ? first
                                    : const GlassAppearance(
                                        colorModel: GlassColorModel.direct(
                                          brightness: Brightness.light,
                                        ),
                                        tint: Color(0x60FF8040),
                                      ),
                              ),
                            ),
                          ],
                        );
                        return LiquidGlassVisibility(
                          visibility: change == _Change.visibility ? value : 1,
                          child: grouped
                              ? LiquidGlassBlendGroup(child: children)
                              : children,
                        );
                      },
                    ),
                  ),
              ],
            ),
          );

          await tester.pumpWidget(buildScene(fresh: false));
          await tester.pumpAndSettle();
          final before = await binding.nextFrameBytes(tester);
          final layer = glassLayerOf(tester);
          final renderer = layer.gpuGeometryRenderer;
          final renderCount = renderer.debugRenderCount;
          // Verify retained resource identity, not just submission counts.
          final page = layer.debugPageImage;
          progress.value = 0.4;
          final animated = await binding.nextFrameBytes(tester);
          expect(animated, isNot(orderedEquals(before)));
          expect(
            renderer.debugRenderCount,
            change.keepsAtlas ? renderCount : renderCount + 1,
          );
          if (change.keepsAtlas) {
            expect(layer.debugPageImage, same(page));
          }

          Uint8List? hidden;
          if (change.keepsAtlas) {
            progress.value = 0;
            hidden = await binding.nextFrameBytes(tester);
            expect(layer.debugBackdropFilterLayer, isNull);
            expect(renderer.debugRenderCount, renderCount);
            expect(layer.debugPageImage, same(page));
            progress.value = 1;
            final restored = await binding.nextFrameBytes(tester);
            expect(
              largestDifference(restored, before),
              lessThanOrEqualTo(heldImageDrift),
              reason: 'Restored glass reads a held image of its copy.',
            );
            // Zero changes contributor membership; restoration may rebuild
            // once, but the nonzero animation above must stay uniform-only.
            expect(renderer.debugRenderCount, renderCount + 1);
            progress.value = 0.4;
            expect(
              await binding.nextFrameBytes(tester),
              orderedEquals(animated),
            );
            expect(renderer.debugRenderCount, renderCount + 1);
          }

          await tester.pumpWidget(buildScene(fresh: true));
          await tester.pumpAndSettle();
          final reference = await binding.nextFrameBytes(tester);
          expect(
            largestDifference(animated, reference),
            lessThanOrEqualTo(heldImageDrift),
            reason:
                'Retained material inputs must match a fresh static frame, '
                'which reads its copy from the scene where the retained '
                'frame reads a held image of it.',
          );
          if (hidden != null) {
            await tester.pumpWidget(
              buildScene(fresh: true, includeGlass: false),
            );
            expect(
              hidden,
              orderedEquals(await binding.nextFrameBytes(tester)),
              reason: 'Hidden glass must leave the backdrop untouched.',
            );
          }
        },
        skip: skipProperGlassTests,
      );
    }
  }

  for (final initiallyHidden in [false, true]) {
    testWidgets(
      'a hidden layer settles instead of repainting '
      '(initiallyHidden: $initiallyHidden)',
      (tester) async {
        final visibility = ValueNotifier<double>(initiallyHidden ? 0 : 1);
        addTearDown(visibility.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Colors.white),
                ),
                RawGlassLayer(
                  child: ValueListenableBuilder<double>(
                    valueListenable: visibility,
                    builder: (_, value, __) => Center(
                      child: LiquidGlassVisibility(
                        visibility: value,
                        child: const RawGlass(
                          shape: LiquidOval(),
                          child: SizedBox.square(dimension: 80),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        final layer = glassLayerOf(tester);
        if (!initiallyHidden) {
          visibility.value = 0;
          await tester.pump();
          await tester.pump();
        }
        final settledPaints = layer.debugPaintCount;
        // A pump only composites when a frame is scheduled; schedule each
        // one so every tick runs the compositor-translation poll.
        for (var frame = 0; frame < 6; frame++) {
          binding.scheduleFrame();
          await tester.pump();
        }
        expect(
          layer.debugPaintCount,
          settledPaints,
          reason: 'An idle glass layer must not repaint while frames run.',
        );
      },
      skip: skipProperGlassTests,
    );
  }
}

/// What the progress animates on two shapes of one layer.
enum _Change {
  /// The visibility of both shapes, which look alike: the atlas stays, hidden
  /// glass draws no backdrop filter and leaves the backdrop untouched, and
  /// restored glass reads a held image of its copy.
  visibility(
    'a visibility change of glass that looks alike, which keeps its '
    'atlas,',
  ),

  /// The tint of the first shape.
  tint('a tint change of one shape'),

  /// The saturation of the first shape.
  saturation('a saturation change of one shape');

  const _Change(this.label);

  final String label;

  bool get keepsAtlas => this == visibility;
}
