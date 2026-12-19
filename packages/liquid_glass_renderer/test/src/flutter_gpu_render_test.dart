import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';

import 'gpu_test_helpers.dart';
import 'shared.dart';

/// The timeout of a test that waits for the GPU to run its passes. A loaded
/// host runs them late, so such a test waits on a condition this bounds,
/// never on a clock of its own.
const _gpuWaitTimeout = Timeout(Duration(minutes: 3));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'asset renderers share immutable pipeline resources',
    () async {
      final first = await createGeometryRenderer();
      final second = await createGeometryRenderer();

      expect(
        identical(first.debugPipelineIdentity, second.debugPipelineIdentity),
        isTrue,
      );

      renderTestRectangle(first);
      renderTestRectangle(second);
      expect(first.debugScratchBuffers, greaterThan(0));
      expect(first.debugScratchBuffers, second.debugScratchBuffers);
    },
    skip: expectFlutterGpuFallback,
  );

  test(
    'bytes a pass reads are written over only once the GPU has run the pass',
    () async {
      final renderer = await createGeometryRenderer();
      // Passes the GPU has not run yet hold their bytes: the scratch grows
      // instead of writing over them.
      final before = renderer.debugScratchBuffers;
      var renders = 0;
      late ui.Image last;
      while (renderer.debugScratchBuffers < before + 2) {
        last = renderTestRectangle(renderer, centerX: 16.0 + renders % 7).image;
        renders++;
        expect(renders, lessThan(4000));
      }
      // Once the GPU has run them, the same amount of drawing fits in the
      // buffers there are. The first passes wait for their pipelines, so
      // how long that takes is not known: each round reads the last atlas
      // back, which waits for the GPU, and the test's timeout bounds them.
      var running = true;
      addTearDown(() => running = false);
      var reused = false;
      for (var wait = 10; running && !reused; wait = math.min(wait * 2, 1000)) {
        await last.toByteData();
        await Future<void>.delayed(Duration(milliseconds: wait));
        final held = renderer.debugScratchBuffers;
        for (var index = 0; index < renders; index++) {
          last = renderTestRectangle(
            renderer,
            centerX: 16.0 + index % 7,
          ).image;
        }
        reused = renderer.debugScratchBuffers == held;
      }
      expect(reused, isTrue);
    },
    skip: expectFlutterGpuFallback,
    timeout: _gpuWaitTimeout,
  );

  test(
    'a new atlas releases the image of the last, which scenes hold',
    () async {
      final renderer = await createGeometryRenderer();

      ui.Image render(int size) => renderer
          .renderAtlas(
            Tiling.shapes(
              testRectangle(),
              width: size,
              height: size,
              reach: testReach,
            ),
          )
          .image;

      final first = render(33);
      final larger = render(130);
      final smallerAgain = render(32);

      expect(identical(first, larger), isFalse);
      expect(first.debugDisposed, isTrue);
      expect(larger.debugDisposed, isTrue);
      expect(smallerAgain.debugDisposed, isFalse);
    },
    skip: expectFlutterGpuFallback,
  );

  test(
    'geometry image keeps asymmetric rows in top-down order',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final renderer = await createGeometryRenderer();

      final image = renderer
          .renderAtlas(
            Tiling.shapes(
              ShapeSet.rows(
                shapes: [
                  ...ShapeSet.row(
                    type: RawShapeType.squircle,
                    width: 20,
                    height: 20,
                    radius: 0,
                    center: const Offset(32, 16),
                  ),
                  ...ShapeSet.row(
                    type: RawShapeType.squircle,
                    width: 50,
                    height: 20,
                    radius: 0,
                    center: const Offset(32, 48),
                  ),
                ],
                boxes: const [22, 6, 42, 26, 7, 38, 57, 58],
              ),
              width: 64,
              height: 64,
              reach: testReach,
            ),
          )
          .image;
      final atlas = await AtlasTexels.read(image);

      expect(
        atlas.inwardAt(10, 16),
        lessThan(0),
        reason: 'top row must stay narrow',
      );
      expect(
        atlas.inwardAt(10, 48),
        greaterThan(0),
        reason: 'bottom row must be wide',
      );
    },
    skip: expectFlutterGpuFallback,
    timeout: _gpuWaitTimeout,
  );

  test(
    'shared host buffer handles more than 32 layer submissions per frame',
    () async {
      final renderers = await Future.wait(
        List.generate(40, (_) => createGeometryRenderer()),
      );

      ui.Image? finalImage;
      for (var i = 0; i < renderers.length; i++) {
        finalImage = renderTestRectangle(
          renderers[i],
          centerX: i.isEven ? 16 : 17,
        ).image;
      }

      final atlas = await AtlasTexels.read(finalImage!);
      expect(atlas.inwardAt(17, 32), greaterThan(0));
    },
    skip: expectFlutterGpuFallback,
  );
}
