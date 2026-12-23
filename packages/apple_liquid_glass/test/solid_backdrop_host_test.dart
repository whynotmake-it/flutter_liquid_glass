@Tags(['macos_pixels'])
library;

// Run with `flutter test --enable-impeller --enable-flutter-gpu`: without
// Impeller there is no glass to read.
//
// Glass on a section's card, or on an app's card that says its color, reads
// the card's color, not the screen.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/capturing_view.dart';
import 'support/glass_reads.dart';

const _viewSize = Size(402, 400);
const _dpr = 3.0;

Widget _button() => GlassButton(
  onPressed: () {},
  child: const SizedBox(width: 120, height: 20),
);

Widget _row({required bool reads}) => GlassListRow(
  accessories: [
    GlassListAccessory.custom(
      reads ? GlassMaterialScope.opaque(child: _button()) : _button(),
    ),
  ],
  child: const SizedBox(),
);

// Paints what a photo would, in the card's own layer.
Widget _photo() => SizedBox(
  height: 100,
  child: ColoredBox(
    color: _photoColor,
    child: Center(child: _button()),
  ),
);

// A card of the app's own color, which says so for what it holds.
Widget _ownCard() => GlassMaterialScope.opaque(
  color: _cardColor,
  child: SizedBox(
    height: 100,
    child: ColoredBox(
      color: _cardColor,
      child: Center(child: _button()),
    ),
  ),
);

Widget _highlightingRow() => GlassListRow(
  onPressed: () {},
  accessories: [GlassListAccessory.custom(_button())],
  child: const SizedBox(),
);

Widget _page(CapturingView view, Widget content) {
  return View(
    view: view,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: _viewSize, devicePixelRatio: _dpr),
        child: GlassScope(
          renderer: const LiquidGlassRenderer(),
          child: ColoredBox(
            color: const Color(0xFFD02020),
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: GlassListSection(
                  style: const GlassListStyle(
                    backgroundColor: WidgetStatePropertyAll(
                      Color(0xFF2C2C2E),
                    ),
                  ),
                  children: [content],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<(RgbaPixels, LiquidGlassFrameReport)> _draw(
  WidgetTester tester,
  CapturingView view,
  Widget content,
) async {
  final reads = GlassReadsProbe();
  await view.empty();
  await tester.pumpWidget(_page(view, content), wrapWithView: false);
  await loadGlass(tester);
  await reads.pumpFrames(tester, 2);
  return (await view.pixels(), reads.last);
}

const _photoColor = Color(0xFF20D040);
const _cardColor = Color(0xFF2C2C2E);

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);
  testWidgets('a control on a row reads nothing and looks the same', (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final (read, readReport) = await _draw(tester, view, _row(reads: true));
    final (solid, solidReport) = await _draw(tester, view, _row(reads: false));
    expect(readReport.reads, isNotEmpty);
    expect(solidReport.reads, isEmpty);

    var sum = 0;
    var max = 0;
    var inside = 0;
    for (var y = 60 * 3; y < 240 * 3; y++) {
      for (var x = 40 * 3; x < 362 * 3; x++) {
        final at = (y * read.width + x) * 4;
        for (var c = 0; c < 3; c++) {
          final d = (read.bytes[at + c] - solid.bytes[at + c]).abs();
          sum += d;
          if (d > max) max = d;
        }
        inside++;
      }
    }
    expect(max, lessThan(40));
    expect(sum / (inside * 3), lessThan(2));
  }, skip: skipWithoutCopies);

  testWidgets('glass over a picture on a card reads the picture', (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final (pixels, report) = await _draw(tester, view, _photo());
    expect(report.reads, isNotEmpty);

    final pixel = pixels.at(Offset(_viewSize.width / 2, 60 + 50));
    expect(pixel.g, greaterThan(pixel.r + 40));
  }, skip: skipWithoutCopies);

  testWidgets("glass on an app's card that says its color reads nothing", (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final (_, report) = await _draw(tester, view, _ownCard());
    expect(report.reads, isEmpty);
  }, skip: skipWithoutCopies);

  testWidgets('a control on a row that highlights reads', (tester) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final (_, report) = await _draw(tester, view, _highlightingRow());
    expect(report.reads, isNotEmpty);
  }, skip: skipWithoutCopies);
}
