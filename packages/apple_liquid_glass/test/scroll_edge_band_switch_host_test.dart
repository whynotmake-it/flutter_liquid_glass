@Tags(['macos_pixels'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';

import 'support/capturing_view.dart';
import 'support/scroll_edge.dart';

const _dpr = 3.0;

Widget _page(ScrollController controller, {required bool hard}) => MediaQuery(
  data: const MediaQueryData(size: Size(300, 400), devicePixelRatio: _dpr),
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

Future<RgbaPixels> _capture(WidgetTester tester, {required bool copies}) {
  expect(scrollEdgeBand(tester).serves, copies);
  return boundaryPixels(tester, find.byKey(scrollEdgePage), pixelRatio: _dpr);
}

// The page drawn afresh at [offset], its band read one way from its first
// frame.
Future<RgbaPixels> _fresh(
  WidgetTester tester, {
  required bool hard,
  required bool copies,
  required double offset,
}) async {
  debugLiquidGlassReadsCopies = copies;
  final controller = ScrollController(initialScrollOffset: offset);
  addTearDown(controller.dispose);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_page(controller, hard: hard));
  await tester.pumpMotionFrames(3);
  return _capture(tester, copies: copies);
}

void main() {
  setUp(() {
    final copies = debugLiquidGlassReadsCopies;
    addTearDown(() => debugLiquidGlassReadsCopies = copies);
  });

  // A band moves between reading the backdrop and reading a copy as the
  // frame's plan changes: each frame draws what a band that always read it
  // that way draws, and the two ways lie within what their blurs part by.
  for (final hard in [false, true]) {
    testWidgets('a ${hard ? 'hard' : 'soft'} band read one way, then the '
        'other, frame by frame as content crosses it, draws each frame as '
        'that way alone does', (tester) async {
      tester.view.physicalSize = const Size(300 * _dpr, 400 * _dpr);
      tester.view.devicePixelRatio = _dpr;
      addTearDown(tester.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      debugLiquidGlassReadsCopies = false;
      await tester.pumpWidget(_page(controller, hard: hard));
      controller.jumpTo(200);
      await tester.pumpMotionFrames(10);
      final frames = <(double, bool, RgbaPixels)>[];
      for (var f = 0; f < 6; f++) {
        final copies = f.isOdd;
        final offset = 200.0 + 7 * (f + 1);
        debugLiquidGlassReadsCopies = copies;
        controller.jumpTo(offset);
        await tester.pump(glassPumpStep);
        frames.add((offset, copies, await _capture(tester, copies: copies)));
      }
      for (final (offset, copies, drawn) in frames) {
        final alone = await _fresh(
          tester,
          hard: hard,
          copies: copies,
          offset: offset,
        );
        final other = await _fresh(
          tester,
          hard: hard,
          copies: !copies,
          offset: offset,
        );
        expect(
          meanDifferenceInBand(drawn, alone),
          lessThan(0.05),
          reason: 'at $offset, ${copies ? 'a copy' : 'the backdrop'}',
        );
        expect(
          meanDifferenceInBand(drawn, other),
          lessThan(1.4),
          reason:
              'at $offset. NEAR: where the mask narrows the blur, the '
              "backdrop mixes up to three of Impeller's blurs and the copy "
              "two of its levels, and the fill is Impeller's blur, cut short "
              "of its tails, on one and the copy's cells on the other, apart "
              "most by the screen's edge: up to 1.27 levels on average, under "
              'the hard band.',
        );
      }
    }, skip: skipWithoutCopies);
  }
}
