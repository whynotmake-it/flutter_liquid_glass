@Tags(['macos_pixels'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'support/capturing_view.dart';
import 'support/scroll_edge.dart';

const _light = LiquidGlassSettings.custom(
  colorModel: LiquidGlassColorModel.ios27Regular(),
  blur: 2.1,
);

Widget _page(
  ScrollController controller,
  double dpr, {
  required bool hard,
  required bool glass,
}) => MediaQuery(
  data: MediaQueryData(size: const Size(300, 400), devicePixelRatio: dpr),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          height: 400,
          child: RepaintBoundary(
            key: scrollEdgePage,
            child: GlassPageScaffold(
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
                    // Hard edges every few pixels, where the frost's
                    // taps part most from Impeller's blur.
                    for (var i = 0; i < 40; i++)
                      Container(
                        height: 30,
                        color: Color(
                          0xFF000000 | (i * 2654435761) & 0xFFFFFF,
                        ),
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.only(left: 10.0 + i * 5),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 3,
                              height: 30,
                              child: ColoredBox(color: Color(0xFFFFFFFF)),
                            ),
                            if (glass && i.isEven)
                              const Padding(
                                padding: EdgeInsets.only(left: 40),
                                child: SizedBox(
                                  width: 60,
                                  height: 24,
                                  child: LiquidGlassLayer(
                                    settings: _light,
                                    child: LiquidGlass(
                                      shape: LiquidRoundedSuperellipse(
                                        radius: 12,
                                      ),
                                      child: SizedBox.expand(),
                                    ),
                                  ),
                                ),
                              ),
                          ],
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
  ),
);

Future<RgbaPixels> _scrolled(
  WidgetTester tester,
  double dpr, {
  required bool glass,
  required bool serves,
}) async {
  final pixels = await scrolledPixels(
    tester,
    (controller) => _page(controller, dpr, hard: false, glass: glass),
    pixelRatio: dpr,
  );
  expect(scrollEdgeBand(tester).serves, serves);
  return pixels;
}

void main() {
  for (final dpr in [2.625, 3.0]) {
    testWidgets('the band at $dpr frosts a copy drawn in the frame over '
        'glass as the backdrop read does', (tester) async {
      tester.view.physicalSize = Size(300 * dpr, 400 * dpr);
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      debugLiquidGlassReadsCopies = false;
      final backdrop = await _scrolled(tester, dpr, glass: true, serves: false);
      debugLiquidGlassReadsCopies = true;
      debugGlassPolicy = const PlanPolicy(maxPasses: 64);
      final copied = await _scrolled(tester, dpr, glass: true, serves: true);
      expect(scrollEdgeBand(tester).debugImageCopy, isNull);
      expect(
        meanDifferenceInBand(backdrop, copied),
        lessThan(1),
        reason:
            'NEAR: where the mask narrows the blur, the backdrop mixes up to '
            "three of Impeller's blurs and the copy two of its levels, and "
            "the fill is Impeller's blur, cut short of its tails, on one and "
            "the copy's cells on the other, apart most by the screen's edge: "
            '0.93 levels apart on average at 2.625, 0.90 at 3.',
      );
    }, skip: skipWithoutCopies);
  }
}
