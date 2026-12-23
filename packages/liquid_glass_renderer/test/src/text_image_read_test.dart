// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the drawing test returns early.
@Tags(['composer'])
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _physicalSize = Size(780, 1082);

// The bar over the text: glass frosted by 2 points, or a frost filter as
// wide, each reading a copy of 2 x 2 device pixels a pixel.
const _bar = Rect.fromLTWH(0, 90, 260, 260);

final _bars = <String, Widget>{
  'glass': Positioned.fill(
    child: RepaintBoundary(
      child: RawGlassLayer(
        settings: const GlassOptics.ios27Regular().copyWith(blur: 2),
        child: Stack(
          children: [
            Positioned.fromRect(
              rect: _bar,
              child: const RawGlass(
                shape: LiquidRoundedSuperellipse(radius: 24),
                child: SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
  'a frost filter': Positioned.fromRect(
    rect: _bar,
    child: const RepaintBoundary(
      child: LiquidGlassBackdropFilter(
        effect: LiquidGlassFilterEffect.frost(sigma: 2),
        child: SizedBox.expand(),
      ),
    ),
  ),
};

// Rows of text under [bar], each row a twelfth of a point right of the one
// above it: at 3 device pixels a point and 2 a pixel of the copy, the rows
// start on each eighth of the copy's pixel, the edges of the quarters text
// is drawn at among them.
Widget _scene(Widget bar) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: ColoredBox(color: Color(0xFFF59E0B))),
      ),
      for (var row = 0; row < 12; row++)
        Positioned(
          left: 12 + row / 12,
          top: 100.0 + row * 20,
          child: const Text(
            'WWWW iiii MMMM',
            style: TextStyle(fontSize: 18, color: Color(0xFFFFFFFF)),
          ),
        ),
      bar,
    ],
  ),
);

void main() => runTextImageReadTests(SubmittedSceneBinding());

/// Shared host/device workload: the host's test font steps by a quarter of
/// the copy's pixel as the device's fonts do.
void runTextImageReadTests(SubmittedSceneCapture binding) {
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() {
    GlassComposer.debugOnPlan = null;
    debugGlassPolicy = const PlanPolicy();
  });

  // Impeller draws text in a copy coarser than the screen on the quarter of
  // the copy's pixel it falls on. The frame adds the read's layers a hair
  // above and left of their pixels; an image of the copy drawn where they
  // lie put text on an edge of a quarter one quarter aside, and glass stepped
  // over it as it went from the image to the frame.
  for (final MapEntry(key: name, value: bar) in _bars.entries) {
    testWidgets('text under $name lies on the same quarters of the pixels of '
        'its copy in an image of the copy as in the frame', (tester) async {
      binding.captureView(tester, _physicalSize, devicePixelRatio: 3);
      GlassPlan? plan;
      GlassComposer.debugOnPlan = (_, next) => plan = next;

      Future<Uint8List> drawn(ReadForce force) async {
        debugGlassPolicy = PlanPolicy(forceSource: (_, _) => force);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_scene(bar));
        final bytes = await binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
        final read = plan!.reads.single;
        expect(read.layout.share, 2);
        expect(
          read.source,
          force == ReadForce.image ? isA<ImageRead>() : isA<SceneRead>(),
        );
        return bytes;
      }

      final image = await drawn(ReadForce.image);
      final inFrame = await drawn(ReadForce.scene);
      expect(largestDifference(image, inFrame), lessThanOrEqualTo(2));
    }, skip: skipProperGlassTests);
  }
}
