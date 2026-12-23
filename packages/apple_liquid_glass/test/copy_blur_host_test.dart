// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the copy
// is drawn as Impeller draws it.
//
// The band's copy is the renderer's: the test turns copies on under
// flutter test and asks whether one serves.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'support/capturing_view.dart';
import 'support/scroll_edge.dart';

const _transition = ValueKey('transition');

Widget _page(ScrollController controller, {required bool turned}) => MediaQuery(
  data: const MediaQueryData(
    size: Size(300, 400),
    devicePixelRatio: 3,
    padding: EdgeInsets.only(top: 62),
    viewPadding: EdgeInsets.only(top: 62),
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
              backgroundColor: const Color(0xFF000000),
              navigationBar: const PreferredSize(
                preferredSize: Size.fromHeight(60),
                child: SizedBox(height: 60),
              ),
              child: GlassContentScroll(
                edgeEffects: const GlassScrollEdgeEffects(
                  top: GlassScrollEdgeEffect.hard,
                ),
                child: ListView(
                  controller: controller,
                  children: [
                    for (var i = 0; i < 40; i++)
                      SizedBox(
                        height: 30,
                        child: i == 7
                            ? Center(
                                child: MotionTransition(
                                  key: _transition,
                                  rotation: turned
                                      ? const AlwaysStoppedAnimation(0.3)
                                      : null,
                                  scale: turned
                                      ? const AlwaysStoppedAnimation(0.8)
                                      : null,
                                  borderRadius: turned
                                      ? BorderRadius.circular(6)
                                      : null,
                                  opacity: const AlwaysStoppedAnimation(0.7),
                                  blur: const AlwaysStoppedAnimation(4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (var j = 0; j < 4; j++)
                                        Container(
                                          width: 12,
                                          height: 20,
                                          margin: const EdgeInsets.all(3),
                                          color: const Color(0xFFFFFFFF),
                                        ),
                                    ],
                                  ),
                                ),
                              )
                            : ColoredBox(
                                color: Color(
                                  0xFF000000 | (i * 2654435761) & 0x7F7F7F,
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
    ),
  ),
);

Future<RgbaPixels> _scrolled(
  WidgetTester tester, {
  bool turned = false,
}) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_page(controller, turned: turned));
  await tester.pump();
  // The transition and its blur's reach lie under the status bar, where
  // the band's mask is whole.
  controller.jumpTo(316);
  await tester.pumpMotionFrames(60);
  final transition = tester.getRect(find.byKey(_transition));
  expect(transition.top, greaterThan(12));
  expect(
    transition.bottom + 12,
    lessThan(scrollEdgeBand(tester).dissolve.whole),
  );
  return boundaryPixels(tester, find.byKey(scrollEdgePage), pixelRatio: 3);
}

// The largest channel difference between [a] and [b] over the rows where
// the band's mask is whole: below them the backdrop narrows the band's blur
// by its mask, where a filtered copy shows the mask's alpha over one blur.
int _difference(WidgetTester tester, RgbaPixels a, RgbaPixels b) {
  final rows = (scrollEdgeBand(tester).dissolve.whole * 3).floor();
  var largest = 0;
  for (var i = 0; i < rows * a.width * 4; i++) {
    final d = (a.bytes[i] - b.bytes[i]).abs();
    if (d > largest) largest = d;
  }
  return largest;
}

// NEAR: Impeller averages what it blurs widely into cells from the corner
// of what it blurs, the copy's layer here and the screen for the backdrop.
// At the band's sigma, asked for 1 / 0.84 more than Impeller delivers, the
// two part by up to 5 levels across the transition's edges, 2 at the sigma
// asked. A blur cut at the copy's edge parts by tens.
const _gridNear = 'Impeller blurs on cells from the corner of what it blurs';

void main() {
  // The copy bounds the blur's layer by the transition's content; bounded
  // any tighter, the blur would be cut.
  testWidgets('a blurred transition under a copy blurs as it does on the '
      'screen', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // The band's filtered copy draws as the backdrop read where its mask is
    // whole; the shader frost is NEAR.
    debugGlassPolicy = const PlanPolicy(shaderBlurs: false);

    debugLiquidGlassReadsCopies = false;
    final backdrop = await _scrolled(tester);

    debugLiquidGlassReadsCopies = true;
    final copied = await _scrolled(tester);
    expect(scrollEdgeBand(tester).serves, isTrue);
    // The copy reads as far as the blur's reach, the backdrop reads the pass.
    expect(
      _difference(tester, backdrop, copied),
      lessThanOrEqualTo(5),
      reason: _gridNear,
    );
  }, skip: skipWithoutCopies);

  testWidgets('a turned, scaled, clipped, faded and blurred transition under '
      'a copy draws as it does on the screen', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    debugGlassPolicy = const PlanPolicy(shaderBlurs: false);

    debugLiquidGlassReadsCopies = false;
    final backdrop = await _scrolled(tester, turned: true);

    debugLiquidGlassReadsCopies = true;
    final copied = await _scrolled(tester, turned: true);
    expect(scrollEdgeBand(tester).serves, isTrue);
    expect(
      _difference(tester, backdrop, copied),
      lessThanOrEqualTo(5),
      reason: _gridNear,
    );
  }, skip: skipWithoutCopies);
}
