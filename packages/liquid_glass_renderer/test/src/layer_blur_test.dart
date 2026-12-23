@Tags(['macos_pixels', 'composer'])
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart'
    show LiquidGlassFrameReport, LiquidGlassFrameReports, LiquidGlassReadSource;
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/composer/tracked_plan_site.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

const _key = ValueKey('screen');
const _width = 260;

// How the glass of a test reads what lies under it.
enum _Reads {
  copy,
  // A Flutter backdrop filter under the glass: the copies are on, but its
  // read keeps to the backdrop.
  backdropUnder,
  noCopies,
}

// A live layer of one capsule with content over a red to blue gradient,
// its frames from [frame], on fake glass where [fake], over a Flutter
// backdrop filter where [filterUnder].
Widget _scene(
  ValueListenable<LiquidGlassLayerFrame> frame, {
  required bool fake,
  required bool filterUnder,
  double shift = 0,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: LiquidGlassTheme.merge(
    fallback: fake
        ? LiquidGlassFallback.always
        : LiquidGlassFallback.whereUnavailable,
    child: RepaintBoundary(
      key: _key,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: const [Color(0xFFFF0000), Color(0xFF0000FF)],
                    begin: Alignment(-1 + shift, -1),
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
          if (filterUnder)
            Positioned.fromRect(
              rect: const Rect.fromLTWH(40, 80, 180, 120),
              child: const ClipRect(
                child: BackdropFilter(
                  filter: ColorFilter.matrix([
                    1, 0, 0, 0, 0, //
                    0, 1, 0, 0, 0, //
                    0, 0, 1, 0, 0, //
                    0, 0, 0, 1, 0, //
                  ]),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          Positioned.fill(
            child: LiquidGlassLayer.live(
              frame: frame,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: const Rect.fromLTWH(60, 100, 140, 80),
                    child: const LiquidGlass(
                      shape: LiquidRoundedSuperellipse.capsule,
                      child: Center(
                        child: SizedBox.square(
                          dimension: 20,
                          child: ColoredBox(color: Color(0xFF00FF00)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

List<int> _at(Uint8List pixels, int x, int y) {
  final i = (y * _width + x) * 4;
  return pixels.sublist(i, i + 4);
}

void main() {
  for (final fake in [false, true]) {
    for (final reads in _Reads.values) {
      testWidgets("a live layer's blur blurs its glass and child together "
          'where the glass reads a copy, and leaves both sharp where it reads '
          'its backdrop (${reads.name}, fake: $fake)', (tester) async {
        debugLiquidGlassReadsCopies = reads != _Reads.noCopies;
        final filterUnder = reads == _Reads.backdropUnder;
        useView(tester, const Size(260, 280));
        final frame = ValueNotifier(
          const LiquidGlassLayerFrame(
            settings: LiquidGlassSettings.ios27Regular(),
          ),
        );
        addTearDown(frame.dispose);

        Future<Uint8List> drawn(double blur) async {
          frame.value = LiquidGlassLayerFrame(
            settings: const LiquidGlassSettings.ios27Regular(),
            contentBlurSigma: blur,
          );
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            _scene(frame, fake: fake, filterUnder: filterUnder, shift: 0.3),
          );
          await tester.pumpWidget(
            _scene(frame, fake: fake, filterUnder: filterUnder),
          );
          await tester.pump();
          return boundaryPixels(tester, find.byKey(_key));
        }

        Iterable<ImageFilterLayer> blurs() =>
            tester.layers.whereType<ImageFilterLayer>();

        final sharp = await drawn(0);
        expect(blurs(), isEmpty);
        final blurred = await drawn(10);
        final glass = tester.allRenderObjects
            .whereType<TransformTrackingRenderObjectMixin>()
            .first;
        final fate = switch (glass.attachment) {
          final TrackedPlanSite site => site.fate,
          _ => null,
        };
        if (reads != _Reads.copy) {
          if (reads == _Reads.backdropUnder) {
            expect(fate, isA<LeadFate>());
            expect((fate! as LeadFate).read.source, isA<BackdropRead>());
          }
          expect(blurs(), isEmpty);
          expect(largestDifference(sharp, blurred), 0);
          return;
        }
        // One blur over the glass's own layer and its content.
        final blur = blurs().single;
        expect(
          glass.layer!.parent == blur ||
              _ancestors(glass.layer!).contains(blur),
          isTrue,
        );
        // It reads a copy, never its backdrop, which inside the blur's layer
        // would be empty.
        expect(fate, isA<LeadFate>());
        expect((fate! as LeadFate).read.source, isNot(isA<BackdropRead>()));
        // Inside, the glass still shows what lies under it.
        expect(
          largestDifference(_at(sharp, 80, 140), _at(blurred, 80, 140)),
          lessThan(12),
        );
        // The content's green spreads past its square.
        expect(_at(blurred, 130, 152)[1], greaterThan(_at(sharp, 130, 152)[1]));
        // The glass's edge spreads past the capsule, and well past it the
        // backdrop stays as it was.
        expect(
          largestDifference(_at(sharp, 54, 140), _at(blurred, 54, 140)),
          greaterThan(0),
        );
        expect(largestDifference(_at(sharp, 8, 140), _at(blurred, 8, 140)), 0);
      }, skip: skipProperGlassTests);
    }
  }

  testWidgets('glass whose blur animates over a still backdrop comes to hold '
      'an image of what lies under it, and draws as a fresh read of it does', (
    tester,
  ) async {
    debugLiquidGlassReadsCopies = true;
    useView(tester, const Size(260, 280));
    LiquidGlassLayerFrame blurredBy(double blur) => LiquidGlassLayerFrame(
      settings: const LiquidGlassSettings.ios27Regular(),
      contentBlurSigma: blur,
    );
    final frame = ValueNotifier(blurredBy(10));
    addTearDown(frame.dispose);
    await tester.pumpWidget(_scene(frame, fake: false, filterUnder: false));
    await tester.pump();
    await tester.pump();
    final sources = <LiquidGlassReadSource>[];
    void hear(LiquidGlassFrameReport report) =>
        sources.add(report.reads.single.source);
    LiquidGlassFrameReports.addListener(hear);
    addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
    var blur = 10.0;
    for (var i = 0; i < 30; i++) {
      blur -= 0.25;
      frame.value = blurredBy(blur);
      await tester.pump();
    }
    LiquidGlassFrameReports.removeListener(hear);
    // Its own blur changing draws nothing new under the glass: the read
    // buys its image once it held still long enough, and holds it.
    expect(sources.last, LiquidGlassReadSource.heldImage, reason: '$sources');
    final held = await boundaryPixels(tester, find.byKey(_key));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_scene(frame, fake: false, filterUnder: false));
    await tester.pump();
    await tester.pump();
    final fresh = await boundaryPixels(tester, find.byKey(_key));
    for (final (x, y) in const [(80, 140), (130, 152), (54, 140), (8, 140)]) {
      expect(
        largestDifference(_at(held, x, y), _at(fresh, x, y)),
        lessThanOrEqualTo(2),
        reason: 'at ($x, $y)',
      );
    }
  }, skip: skipProperGlassTests);
}

Iterable<Layer> _ancestors(Layer layer) sync* {
  for (var parent = layer.parent; parent != null; parent = parent.parent) {
    yield parent;
  }
}
