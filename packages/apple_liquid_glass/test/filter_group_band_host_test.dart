@Tags(['macos_pixels'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'support/capturing_view.dart';

const _viewSize = Size(300, 400);
const _dpr = 2.0;

Widget _page(
  CapturingView view,
  ScrollController controller, {
  required bool hard,
  bool tints = false,
}) => View(
  view: view,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: Stack(
        children: [
          GlassPageScaffold(
            backgroundColor: const Color(0xFFFFFFFF),
            navigationBar: const PreferredSize(
              preferredSize: Size.fromHeight(60),
              child: SizedBox(height: 60),
            ),
            child: GlassContentScroll(
              edgeEffects: GlassScrollEdgeEffects(
                top: hard
                    ? GlassScrollEdgeEffect.hard
                    : GlassScrollEdgeEffect.soft,
              ),
              child: ListView(
                controller: controller,
                children: [
                  for (var i = 0; i < 40; i++)
                    Container(
                      height: 30,
                      color: Color(0xFF000000 | (i * 2654435761) & 0xFFFFFF),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 10,
            width: tints ? 100 : 44,
            height: 44,
            child: LiquidGlassLayer(
              settings: const LiquidGlassSettings.ios27Clear(),
              child: tints
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final tint in [
                          const Color(0x40FF3B30),
                          const Color(0x40007AFF),
                        ])
                          SizedBox.square(
                            dimension: 44,
                            child: LiquidGlass(
                              shape: const LiquidRoundedSuperellipse(
                                radius: 22,
                              ),
                              tint: tint,
                              child: const SizedBox.expand(),
                            ),
                          ),
                      ],
                    )
                  : const LiquidGlass(
                      shape: LiquidRoundedSuperellipse(radius: 22),
                      child: SizedBox.expand(),
                    ),
            ),
          ),
        ],
      ),
    ),
  ),
);

// The glass over the edge, and its rim.
const _glass = Rect.fromLTRB(236, 6, 288, 58);

Future<(RgbaPixels, bool)> _draw(
  WidgetTester tester,
  CapturingView view, {
  required bool hard,
  required bool groups,
  bool held = false,
  bool tints = false,
}) async {
  debugGlassPolicy = groups
      ? const PlanPolicy()
      : const PlanPolicy(maxShapes: 0);
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await view.empty();
  await tester.pumpWidget(
    _page(view, controller, hard: hard, tints: tints),
    wrapWithView: false,
  );
  await loadGlass(tester);
  await tester.pump();
  controller.jumpTo(200);
  await tester.pumpMotionFrames(60);
  final band = tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;
  if (held) {
    // A read that stood still long enough reads an image.
    for (var i = 0; i < 600 && band.debugImageCopy == null; i++) {
      tester.binding.scheduleFrame();
      await tester.pump(glassPumpStep);
    }
    expect(band.debugImageCopy, isNotNull);
  }
  final merged = band.drawsGroup;
  return (await view.pixels(), merged);
}

// The mean difference of the red, green and blue of [a] and [b].
double _meanDifference(RgbaPixels a, RgbaPixels b) {
  var sum = 0;
  for (var i = 0; i < a.bytes.length; i++) {
    if (i % 4 != 3) sum += (a.bytes[i] - b.bytes[i]).abs();
  }
  return sum / (a.bytes.length * 3 / 4);
}

void main() {
  // Glass that blurs what it shows leaves a scroll edge to a read of its
  // own: these hold the join of glass that blurs nothing, clear glass at the
  // slider's clear end.
  setUp(() {
    debugLiquidGlassReadsCopies = true;
  });

  // Beside the glass. Under it the draw alone is no reference: clear glass
  // that leaves a band to its copy, with no room under that copy for the
  // band's levels, shows the band blurred there but not filled
  // (backdrop_band_fill_test holds what glass shows under a band).
  for (final hard in [false, true]) {
    testWidgets('a ${hard ? 'hard' : 'soft'} edge joins the glass over it', (
      tester,
    ) async {
      final view = CapturingView(
        tester,
        logicalSize: _viewSize,
        pixelRatio: _dpr,
      );
      final (alone, mergedAlone) = await _draw(
        tester,
        view,
        hard: hard,
        groups: false,
      );
      final (merged, mergedOn) = await _draw(
        tester,
        view,
        hard: hard,
        groups: true,
      );
      expect(mergedAlone, isFalse);
      expect(mergedOn, isTrue);
      var sum = 0;
      var count = 0;
      var most = 0;
      for (var i = 0; i < alone.bytes.length; i++) {
        if (i % 4 == 3) continue;
        final pixel = i ~/ 4;
        final at = Offset(
          (pixel % alone.width) / _dpr,
          (pixel ~/ alone.width) / _dpr,
        );
        if (_glass.contains(at)) continue;
        final delta = (alone.bytes[i] - merged.bytes[i]).abs();
        sum += delta;
        count++;
        if (delta > most) most = delta;
      }
      final mean = sum / count;
      expect(mean, lessThan(hard ? 0.1 : 0.3), reason: 'most $most');
      expect(most, lessThanOrEqualTo(3));
    }, skip: skipWithoutCopies);
  }

  // The glass draws the band's frost and fade for all the band covers, not
  // only under the glass.
  testWidgets('an edge and the glass over it cover the band over an image', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final (alone, _) = await _draw(tester, view, hard: false, groups: false);
    final (merged, mergedOn) = await _draw(
      tester,
      view,
      hard: false,
      groups: true,
      held: true,
    );
    expect(mergedOn, isTrue);
    expect(_meanDifference(alone, merged), lessThan(2));
  }, skip: skipWithoutCopies);

  // Glass tinted shape by shape draws with a variant that has no band, so it
  // stays apart from the edge.
  testWidgets('glass tinted per shape over an edge draws as alone', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final (alone, _) = await _draw(
      tester,
      view,
      hard: false,
      groups: false,
      tints: true,
    );
    final (merged, mergedOn) = await _draw(
      tester,
      view,
      hard: false,
      groups: true,
      tints: true,
    );
    expect(mergedOn, isFalse);
    expect(_meanDifference(alone, merged), lessThan(0.5));
  }, skip: skipWithoutCopies);
}
