@Tags(['macos_pixels'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/capturing_view.dart';

const _boundary = ValueKey('screen');

Widget _app(Widget home) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(
    renderer: const LiquidGlassRenderer(),
    traits: const GlassTraitsOverrideData(brightness: Brightness.light),
    child: RepaintBoundary(key: _boundary, child: child),
  ),
  home: home,
);

void main() {
  // List API passport, "Index glyphs and scrubbing" (iOS 27.2 simulator): the
  // titles' ink is the tint, (0, 136, 255), with no background behind them.
  testWidgets('the section index draws its titles in the tint over no '
      'background', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final letters = [
      for (var c = 'A'.codeUnitAt(0); c <= 'Z'.codeUnitAt(0); c++)
        String.fromCharCode(c),
    ];
    await tester.pumpWidget(
      _app(
        ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: GlassSectionIndex(
            titles: letters,
            child: ListView(
              children: [
                for (var i = 0; i < 80; i++)
                  SizedBox(height: 44, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpMotionFrames(10);
    final pixels = await boundaryPixels(
      tester,
      find.byKey(_boundary),
      pixelRatio: 3,
    );
    List<int> screen(Offset at) {
      final (:r, :g, :b, a: _) = pixels.at(at);
      return [r, g, b];
    }

    const pitch = 13.79;
    final strip = tester.getRect(find.byType(InputRegion).last);
    expect(strip.left, moreOrLessEquals(387, epsilon: 0.01));
    final first = strip.center.dy - 12.5 * pitch;
    for (var k = 0; k < 25; k++) {
      expect(
        screen(Offset(394.5, first + (k + 0.5) * pitch)),
        [255, 255, 255],
        reason: 'no background between titles $k and ${k + 1}',
      );
    }
    var inkiest = const [255, 255, 255];
    for (var y = first - 6; y < first + 6; y += 1 / 3) {
      for (var x = 388.0; x < 401; x += 1 / 3) {
        final pixel = screen(Offset(x, y));
        if (pixel[0] < inkiest[0]) inkiest = pixel;
      }
    }
    expect(inkiest[0], lessThanOrEqualTo(12));
    expect(inkiest[1], inInclusiveRange(124, 148));
    expect(inkiest[2], greaterThanOrEqualTo(245));
  });
}
