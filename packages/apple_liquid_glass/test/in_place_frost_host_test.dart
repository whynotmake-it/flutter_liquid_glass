@Tags(['macos_pixels'])
library;

// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the frost is
// a runtime effect, which only Impeller draws.
//
// Every read of a frame frosts its copy through one shader: each has to keep
// the uniforms of its own copy.

import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'support/capturing_view.dart';

const _viewSize = Size(300, 600);
const _dpr = 3.0;

const _wide = Rect.fromLTWH(20, 60, 260, 60);

Widget _glass(Rect rect) => Positioned.fromRect(
  rect: rect,
  child: LiquidGlassLayer(
    // Other refractions keep each in a read of its own.
    settings: LiquidGlassSettings.custom(
      colorModel: const LiquidGlassColorModel.ios27Regular(),
      refractionAmount: 60 + rect.width / 1000,
    ),
    child: const LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 20),
      child: SizedBox.expand(),
    ),
  ),
);

Future<RgbaPixels> _draw(
  WidgetTester tester,
  CapturingView view,
  List<Rect> rects,
) async {
  await view.empty();
  await view.rastered();
  await tester.pumpWidget(
    View(
      view: view,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            const Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: ColoredBox(color: Color(0xFF00C000))),
                  Expanded(child: ColoredBox(color: Color(0xFF0000C0))),
                ],
              ),
            ),
            for (final rect in rects) _glass(rect),
          ],
        ),
      ),
    ),
    wrapWithView: false,
  );
  await loadGlass(tester);
  for (var i = 0; i < 2; i++) {
    await view.rastered();
    await tester.pump(glassPumpStep);
  }
  final pixels = await view.pixels();
  await view.empty();
  view.release();
  return pixels;
}

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);
  testWidgets('glass reads its own copy with other glass in the frame', (
    tester,
  ) async {
    final view = CapturingView(
      tester,
      logicalSize: _viewSize,
      pixelRatio: _dpr,
    );
    final pixels = await _draw(tester, view, const [
      _wide,
      Rect.fromLTWH(30, 200, 100, 300),
      Rect.fromLTWH(200, 520, 60, 60),
    ]);
    (int, int) greenBlue(double x, double y) {
      final pixel = pixels.at(Offset(x, y));
      return (pixel.g, pixel.b);
    }

    // The copy under the wide glass is green on the left, blue on the right.
    final (leftGreen, leftBlue) = greenBlue(_wide.left + 20, _wide.center.dy);
    final (rightGreen, rightBlue) = greenBlue(
      _wide.right - 20,
      _wide.center.dy,
    );
    expect(leftGreen, greaterThan(leftBlue + 40));
    expect(rightBlue, greaterThan(rightGreen + 40));
  }, skip: skipWithoutCopies);
}
