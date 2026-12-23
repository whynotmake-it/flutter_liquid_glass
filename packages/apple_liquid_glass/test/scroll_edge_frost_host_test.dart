// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the band
// frosts its copy through a runtime effect, which only Impeller draws.
//
// The band's copy is the renderer's: the test turns copies on under
// flutter test and asks whether one serves.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/scroll_edge.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'support/capturing_view.dart';
import 'support/scroll_edge.dart';

Widget _page(
  ScrollController controller,
  double dpr, {
  required bool hard,
  Widget bar = const SizedBox(height: 60),
  EdgeInsets padding = EdgeInsets.zero,
}) => MediaQuery(
  data: MediaQueryData(
    size: const Size(300, 400),
    devicePixelRatio: dpr,
    padding: padding,
    viewPadding: padding,
  ),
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
              navigationBar: PreferredSize(
                preferredSize: const Size.fromHeight(60),
                child: bar,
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
                        child: const SizedBox(
                          width: 3,
                          height: 30,
                          child: ColoredBox(color: Color(0xFFFFFFFF)),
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
  required bool hard,
  Widget bar = const SizedBox(height: 60),
  EdgeInsets padding = EdgeInsets.zero,
}) async {
  final pixels = await scrolledPixels(
    tester,
    (controller) =>
        _page(controller, dpr, hard: hard, bar: bar, padding: padding),
    pixelRatio: dpr,
  );
  expect(scrollEdgeBand(tester).serves, debugLiquidGlassReadsCopies);
  return pixels;
}

/// [_scrolled] at [dpr], with the reports of its frames and the images they
/// drew for reads.
Future<(RgbaPixels, {int reports, int images})> _scrolledCountingImages(
  WidgetTester tester,
  double dpr, {
  required bool hard,
}) async {
  var reports = 0;
  var images = 0;
  void hear(LiquidGlassFrameReport report) {
    reports++;
    images += report.imagesDrawn;
  }

  LiquidGlassFrameReports.addListener(hear);
  addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
  final pixels = await _scrolled(tester, dpr, hard: hard);
  LiquidGlassFrameReports.removeListener(hear);
  return (pixels, reports: reports, images: images);
}

int _difference(RgbaPixels a, RgbaPixels b, {required int columns, int? rows}) {
  var largest = 0;
  for (var i = 0; i < a.bytes.length; i++) {
    if ((i ~/ 4) % a.width >= columns) continue;
    if (rows != null && (i ~/ 4) ~/ a.width >= rows) continue;
    final d = (a.bytes[i] - b.bytes[i]).abs();
    if (d > largest) largest = d;
  }
  return largest;
}

void main() {
  setUp(() {
    debugLiquidGlassReadsCopies = true;
  });

  // The band read from a copy at half size against the band read from the
  // backdrop at the screen's pixels, where the mask is whole, under a
  // status bar: below it the two narrow the blur each its own way.
  for (final (dpr, hard, near) in [
    (2.625, true, 7),
    (2.625, false, 8),
    (3.0, true, 8),
    (3.0, false, 5),
  ]) {
    testWidgets('the ${hard ? 'hard' : 'soft'} band at $dpr frosts a copy '
        'at half size near its read of the backdrop, where its mask is '
        'whole', (tester) async {
      tester.view.physicalSize = Size(300 * dpr, 400 * dpr);
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      const status = EdgeInsets.only(top: 62);
      debugGlassPolicy = const PlanPolicy(maxPasses: 0);
      debugLiquidGlassReadsCopies = false;
      final read = await _scrolled(tester, dpr, hard: hard, padding: status);

      debugLiquidGlassReadsCopies = true;
      final frosted = await _scrolled(
        tester,
        dpr,
        hard: hard,
        padding: status,
      );
      // The copy spans the screen's width to its last whole pixel, at half
      // size.
      final copy = scrollEdgeBand(tester).debugImageCopy!;
      expect(copy.place.share, 2);
      expect(copy.rect.width, inInclusiveRange(300 - 1 / dpr, 301));
      final whole = scrollEdgeBand(tester).dissolve.whole;
      expect(whole, greaterThan(40));
      expect(
        _difference(
          read,
          frosted,
          columns: (300 * dpr).floor(),
          rows: (whole * dpr).floor(),
        ),
        lessThanOrEqualTo(near),
        reason:
            "NEAR: the copy's levels blur and fill by cells of its half-size "
            "pixels, Impeller by its own kernel at the screen's: 1 to 3 "
            'levels apart on average over the band.',
      );
    }, skip: skipWithoutCopies);
  }

  testWidgets('a hard band under the status bar carries the hard band '
      "tuning: its mask's frost start and floor, which narrow its blur, its "
      'fade whole', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await scrollPage(
      tester,
      (controller) => _page(
        controller,
        3,
        hard: true,
        padding: const EdgeInsets.only(top: 62),
      ),
    );
    final band = scrollEdgeBand(tester);
    final effect = band.effect as LiquidGlassHardFrostBand;
    final pocket = band.clip.height;
    expect(pocket, greaterThan(62));
    expect(
      effect.frostStart,
      ScrollEdgeTuning.hardFrostStart(pocket, system: 62),
    );
    expect(effect.frostFloor, ScrollEdgeTuning.hardFloor);
    expect(
      effect.taper,
      ScrollEdgeTuning.taperOf(ScrollEdgeTuning.hardBlurOf(pocket - 62)),
    );
    expect(band.dissolve.isNone, isFalse);
    expect(band.dissolve.floor, ScrollEdgeTuning.hardFloor);
    expect(band.dissolve.taper, effect.taper);
    expect(band.dissolve.fadesOut, isFalse);
    expect(
      band.dissolve.whole - band.clip.top,
      moreOrLessEquals(pocket * effect.frostStart),
    );
    expect(band.dissolve.gone, moreOrLessEquals(band.clip.bottom));
  });

  // The view ends inside its last column of pixels at 2.625, which only the
  // frost drawn in the frame covers in part: a screen ends on a pixel. On
  // the row the band's edge splits, the frost drawn in the frame covers
  // each pixel by its share inside the band (NEAR, see
  // recordFrostedInFrame), and the band's fill, read as rows in the frame,
  // rounds once more (LevelStrip.fillRows).
  for (final (dpr, near) in [(2.625, 33), (3.0, 3)]) {
    testWidgets('the band at $dpr frosts a copy drawn in the frame as it '
        'frosts its image', (tester) async {
      tester.view.physicalSize = Size(300 * dpr, 400 * dpr);
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);

      debugGlassPolicy = const PlanPolicy(maxPasses: 0);
      final (image, images: imagesForImage, reports: _) =
          await _scrolledCountingImages(tester, dpr, hard: true);
      expect(scrollEdgeBand(tester).debugImageCopy, isNotNull);
      expect(imagesForImage, greaterThan(0));

      debugGlassPolicy = const PlanPolicy();
      final (inFrame, :images, :reports) = await _scrolledCountingImages(
        tester,
        dpr,
        hard: true,
      );
      expect(scrollEdgeBand(tester).debugImageCopy, isNull);
      expect(reports, greaterThan(0));
      expect(images, 0);
      expect(
        _difference(
          image,
          inFrame,
          columns: (300 * dpr).floor(),
        ),
        lessThanOrEqualTo(near),
      );
    }, skip: skipWithoutCopies);
  }
}
