@Tags(['macos_pixels'])
library;

// Run with `flutter test --enable-impeller --enable-flutter-gpu`: without
// Impeller there is no glass to read.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'support/capturing_view.dart';
import 'support/glass_reads.dart';

const _viewSize = Size(300, 600);
const _dpr = 2.0;

Widget _row(int index) => SizedBox(
  height: 100,
  child: ColoredBox(
    color: index.isEven ? const Color(0xFF00C000) : const Color(0xFF0000C0),
    child: Center(
      child: SizedBox(
        width: 200,
        height: 60,
        child: LiquidGlassLayer(
          // Another refraction keeps each in a read of its own.
          settings: LiquidGlassSettings.custom(
            colorModel: const LiquidGlassColorModel.ios27Regular(),
            refractionAmount: 60 + index / 100,
          ),
          child: const LiquidGlass(
            shape: LiquidRoundedSuperellipse(radius: 20),
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
  ),
);

Widget _list(CapturingView view, ScrollController controller) => View(
  view: view,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ListView.builder(
      controller: controller,
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: 40,
      itemBuilder: (_, index) => RepaintBoundary(child: _row(index)),
    ),
  ),
);

// The switch asks for no frame by itself.
Future<void> _readCopies(WidgetTester tester, bool copies) async {
  debugLiquidGlassReadsCopies = copies;
  tester.binding.scheduleFrame();
  await pacedFrame(tester);
  await pacedFrame(tester);
}

// Whether glass is drawn over the middle of the fourth row, a blue one, of a
// list scrolled by [scrolled]: glass lightens the row under it.
bool _glassOverFourthRow(RgbaPixels pixels, {required double scrolled}) {
  final pixel = pixels.at(Offset(_viewSize.width / 2, 350 - scrolled));
  return pixel.r > 40 && pixel.g > 40;
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);
  testWidgets('glass scrolled over a copy builds no backdrop filter', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(view, controller), wrapWithView: false);
    await loadGlass(tester);
    await pacedFrame(tester);

    final reads = GlassReadsProbe();
    var offset = 0.0;
    for (var i = 0; i < 8; i++) {
      offset += 7;
      controller.jumpTo(offset);
      await pacedFrame(tester);
    }
    final report = reads.last;
    final glass = report.reads.fold(0, (sum, read) => sum + read.glassCount);
    expect(glass, greaterThanOrEqualTo(5));
    expect(
      report.reads.map((r) => r.source),
      isNot(contains(LiquidGlassReadSource.backdrop)),
    );
    // Each read's own filter, which follows the glass, and the two passes of
    // its levels, which follow the screen's grid under it; no more.
    expect(report.filtersBuilt, lessThanOrEqualTo(3 * report.reads.length));
  }, skip: skipWithoutCopies);

  testWidgets(
    'the backdrop filter follows glass scrolled while it read a copy',
    (
      tester,
    ) async {
      final view = CapturingView(
        tester,
        logicalSize: _viewSize,
        pixelRatio: _dpr,
      );
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_list(view, controller), wrapWithView: false);
      await loadGlass(tester);
      await pacedFrame(tester);
      // The glass reads its backdrop at rest, so its filter is bound there,
      // then a copy while it scrolls, then its backdrop again.
      await _readCopies(tester, false);
      await _readCopies(tester, true);
      for (var offset = 7.0; offset < 60; offset += 7) {
        controller.jumpTo(offset);
        await pacedFrame(tester);
      }
      await _readCopies(tester, false);
      final moved = await view.pixels();

      await view.empty();
      final fresh = ScrollController(initialScrollOffset: 56);
      addTearDown(fresh.dispose);
      await tester.pumpWidget(_list(view, fresh), wrapWithView: false);
      await loadGlass(tester);
      await pacedFrame(tester);
      await pacedFrame(tester);
      final direct = await view.pixels();
      expect(_glassOverFourthRow(direct, scrolled: 56), isTrue);

      final (was, now) = (moved.bytes, direct.bytes);
      var off = 0;
      for (var i = 0; i < was.length; i += 4) {
        if ((was[i + 1] - now[i + 1]).abs() > 12 ||
            (was[i + 2] - now[i + 2]).abs() > 12) {
          off++;
        }
      }
      expect(off / (was.length / 4), lessThan(0.002));
    },
    skip: skipWithoutCopies,
  );
}
