import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/capturing_view.dart';
import 'support/scroll_edge.dart';

// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the band
// reads its backdrop through a seed and a blur, which only Impeller's
// compositor draws for real.

Widget _page(
  GlassRenderer renderer,
  ScrollController controller, {
  GlassScrollEdgeEffect edge = GlassScrollEdgeEffect.hard,
  bool reduceTransparency = false,
  bool glass = false,
}) => MediaQuery(
  data: const MediaQueryData(size: Size(200, 400)),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: renderer,
      child: GlassTraitsOverride(
        data: GlassTraitsOverrideData(
          reduceTransparency: reduceTransparency,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            height: 400,
            child: RepaintBoundary(
              key: scrollEdgePage,
              child: GlassPageScaffold(
                backgroundColor: const Color(0xFFFFFFFF),
                navigationBar: const PreferredSize(
                  preferredSize: Size.fromHeight(60),
                  child: SizedBox(height: 60),
                ),
                child: GlassMaterialScope(
                  glass: AlwaysStoppedAnimation<double>(glass ? 1 : 0),
                  child: GlassContentScroll(
                    edgeEffects: GlassScrollEdgeEffects(top: edge),
                    child: ListView(
                      controller: controller,
                      children: [
                        Container(
                          height: 1000,
                          color: const Color(0xFFFF0000),
                          alignment: Alignment.topLeft,
                          padding: const EdgeInsets.only(left: 100),
                          child: const SizedBox(
                            width: 2,
                            height: 1000,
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
    ),
  ),
);

List<int> _pixel(RgbaPixels pixels, int x, int y) {
  final (:r, :g, :b, a: _) = pixels.rgbaAt(x, y);
  return [r, g, b];
}

Future<RgbaPixels> _scrolled(
  WidgetTester tester,
  GlassRenderer renderer, {
  GlassScrollEdgeEffect edge = GlassScrollEdgeEffect.hard,
  bool reduceTransparency = false,
  bool glass = false,
}) => scrolledPixels(
  tester,
  (controller) => _page(
    renderer,
    controller,
    edge: edge,
    reduceTransparency: reduceTransparency,
    glass: glass,
  ),
);

void main() {
  testWidgets('the hard band fades the content toward the background and '
      'blurs it on liquid glass', (tester) async {
    final liquid = await _scrolled(tester, const LiquidGlassRenderer());
    final band = _pixel(liquid, 40, 30);
    expect(band[0], greaterThan(240));
    expect(band[1], inInclusiveRange(100, 160));
    final outside = _pixel(liquid, 40, 200);
    expect(outside, [255, 0, 0]);
    expect(_pixel(liquid, 98, 200), [255, 0, 0]);
    expect(_pixel(liquid, 98, 30)[1], greaterThan(band[1] + 10));
  });

  for (final edge in const [
    GlassScrollEdgeEffect.hard,
    GlassScrollEdgeEffect.soft,
  ]) {
    testWidgets('on glass the $edge band fades the content toward what lies '
        'under it, as far as it fades toward the page on an opaque fill', (
      tester,
    ) async {
      final opaque = await _scrolled(
        tester,
        const LiquidGlassRenderer(),
        edge: edge,
      );
      final glass = await _scrolled(
        tester,
        const LiquidGlassRenderer(),
        edge: edge,
        glass: true,
      );
      // The opaque fill is laid over the band's frost, the mask under it,
      // where UIKit lays its replay: the band's colour matrix and the soft
      // band's dissolving frost then see the faded content, up to 16 levels
      // apart from the fill laid over them (the hard band's within 2).
      for (final y in [4, 20, 40]) {
        final faded = _pixel(opaque, 40, y);
        final masked = _pixel(glass, 40, y);
        for (var c = 0; c < 3; c++) {
          expect(
            masked[c],
            closeTo(faded[c], 16),
            reason: 'row $y channel $c: $masked against $faded',
          );
        }
      }
      expect(_pixel(glass, 40, 300), [255, 0, 0]);
    });
  }

  testWidgets('content that comes onto glass under a scrolled band is '
      'masked from that frame, and back on its fill drawn as before', (
    tester,
  ) async {
    final opaque = await _scrolled(tester, const LiquidGlassRenderer());
    final glass = await _scrolled(
      tester,
      const LiquidGlassRenderer(),
      glass: true,
    );
    final controller = ScrollController(initialScrollOffset: 200);
    addTearDown(controller.dispose);
    Future<RgbaPixels> switchTo({required bool glass}) async {
      await tester.pumpWidget(
        _page(const LiquidGlassRenderer(), controller, glass: glass),
      );
      await tester.settleMotion();
      return boundaryPixels(tester, find.byKey(scrollEdgePage));
    }

    await tester.pumpWidget(const SizedBox());
    final kept = [
      await switchTo(glass: false),
      await switchTo(glass: true),
      await switchTo(glass: false),
    ];
    for (final (i, want) in [opaque, glass, opaque].indexed) {
      for (final y in [4, 20, 40, 300]) {
        expect(
          _pixel(kept[i], 40, y),
          _pixel(want, 40, y),
          reason: 'switch $i, row $y',
        );
      }
    }
  });

  testWidgets('the mask composites content that draws no layer of its own '
      'from the frame it is given, and stops when it is taken away', (
    tester,
  ) async {
    final mask = GlassScrollEdgeMask();
    addTearDown(mask.dispose);
    Future<bool> composites(GlassScrollEdgeMask? mask) async {
      await tester.pumpWidget(
        ScrollEdgeMasked(
          mask: mask,
          child: const ColoredBox(color: Color(0xFFFF0000)),
        ),
      );
      return tester
          .renderObject<RenderScrollEdgeMasked>(find.byType(ScrollEdgeMasked))
          .needsCompositing;
    }

    expect(await composites(null), isFalse);
    expect(await composites(mask), isTrue);
    expect(await composites(null), isFalse);
  });

  testWidgets('flat glass dissolves the band without a blur', (tester) async {
    final flat = await _scrolled(tester, const FlatGlassRenderer());
    final band = _pixel(flat, 40, 30);
    expect(band[1], inInclusiveRange(100, 160));
    expect(_pixel(flat, 97, 30), band);
  });

  for (final edge in [GlassScrollEdgeEffect.hard, GlassScrollEdgeEffect.soft]) {
    testWidgets('under Reduce Transparency the $edge band covers the bar '
        'with the background whole over its hairline', (tester) async {
      final reduced = await _scrolled(
        tester,
        const LiquidGlassRenderer(),
        edge: edge,
        reduceTransparency: true,
      );
      expect(_pixel(reduced, 40, 30), [255, 255, 255]);
      expect(_pixel(reduced, 98, 30), [255, 255, 255]);
      // The hairline: one device pixel of the three in this row.
      expect(_pixel(reduced, 40, 59), [249, 249, 249]);
      expect(_pixel(reduced, 40, 60), [255, 0, 0]);
      expect(_pixel(reduced, 40, 61), [255, 0, 0]);
      expect(_pixel(reduced, 40, 90), [255, 0, 0]);
    });
  }
}
