import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  runGeometrySubmitBatchingTests();
}

/// Three layers rebuilding every frame, each placing an atlas; the middle
/// one mixes appearances, so its atlas has looks beside it and goes to a
/// page of its own. Over copies the other two share a read, and one atlas.
Widget _scene(double t) {
  Widget layer(double width, {bool tinted = false}) => RawGlassLayer(
    settings: const GlassOptics(),
    defaultAppearance: const GlassAppearance(
      colorModel: GlassColorModel.direct(
        brightness: Brightness.light,
        contourStrength: 0.3,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RawGlass(
          shape: const LiquidRoundedSuperellipse(radius: 22),
          child: SizedBox(width: width, height: 44),
        ),
        const SizedBox(width: 8),
        RawGlass(
          shape: const LiquidOval(),
          appearance: tinted
              ? const GlassAppearance(
                  tint: Color(0x552060FF),
                  colorModel: GlassColorModel.direct(
                    brightness: Brightness.light,
                    contourStrength: 0.3,
                  ),
                )
              : null,
          child: const SizedBox(width: 44, height: 44),
        ),
      ],
    ),
  );

  return Directionality(
    textDirection: TextDirection.ltr,
    child: RepaintBoundary(
      child: ColoredBox(
        color: Colors.white,
        child: Stack(
          children: [
            const Positioned.fill(child: GridPaper(color: Colors.black)),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  layer(120 + t),
                  const SizedBox(height: 16),
                  layer(90 + t * 2, tinted: true),
                  const SizedBox(height: 16),
                  layer(150 - t),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Also runs on devices from `example/integration_test`.
void runGeometrySubmitBatchingTests() {
  for (final copies in [false, true]) {
    testWidgets(
      'the atlases of a frame are drawn page by page while its scene is built '
      '(copies=$copies)',
      (tester) async {
        debugLiquidGlassReadsCopies = copies;
        tester.view
          ..physicalSize = const Size(900, 900)
          ..devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_scene(0));
        final postFrameFlushes =
            FlutterGpuGeometryRenderer.debugPostFrameFlushCount;
        for (var frame = 1; frame <= 10; frame++) {
          final passes = FlutterGpuGeometryRenderer.debugDeferredPassCount;
          final submits = FlutterGpuGeometryRenderer.debugBatchedSubmitCount;
          await tester.pumpWidget(_scene(frame * 0.5));
          final framePasses =
              FlutterGpuGeometryRenderer.debugDeferredPassCount - passes;
          final frameSubmits =
              FlutterGpuGeometryRenderer.debugBatchedSubmitCount - submits;
          if (!kDebugMode) continue;
          expect(
            framePasses,
            copies ? 2 : 3,
            reason: copies ? 'one atlas per read' : 'one atlas per layer',
          );
          expect(
            frameSubmits,
            2,
            reason:
                'one pass for the atlases without looks, one for the tinted',
          );
        }
        if (kDebugMode) {
          expect(
            FlutterGpuGeometryRenderer.debugPostFrameFlushCount,
            postFrameFlushes,
            reason: 'the scene build must flush before the scene is rendered',
          );
        }
      },
      skip: skipProperGlassTests,
      tags: copies ? 'composer' : null,
    );
  }
}
