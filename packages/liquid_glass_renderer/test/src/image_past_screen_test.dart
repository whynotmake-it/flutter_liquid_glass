// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass is
// drawn as on a device, and fake glass otherwise.
@Tags(['composer'])
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'shared.dart';

const _boundary = Key('boundary');

Widget _row(int row) => Positioned(
  left: 0,
  right: 0,
  top: row * 20,
  height: 20,
  child: ColoredBox(
    color: row.isEven ? const Color(0xFF204080) : const Color(0xFFF0C040),
  ),
);

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  for (final (where, inner) in [
    ('', (Widget page) => page),
    (
      ', under a clip of its own that cuts it',
      (Widget page) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 0.8,
          child: page,
        ),
      ),
    ),
  ]) {
    testWidgets('an image of a page longer than the screen holds the glass '
        'past its edge$where', (tester) async {
      Future<Uint8List> imageOn(
        double height, {
        bool copies = true,
        bool past = true,
      }) async {
        debugLiquidGlassReadsCopies = copies;
        useView(tester, Size(300, height));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ListView(
              children: [
                RepaintBoundary(
                  key: _boundary,
                  child: inner(
                    SizedBox(
                      height: 600,
                      child: Stack(
                        children: [
                          for (var row = 0; row < 30; row++) _row(row),
                          glassButton(40, 30),
                          glassButton(40, 183),
                          if (past) glassButton(140, 453),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        return boundaryPixels(tester, find.byKey(_boundary));
      }

      // The button past the screen reads its backdrop, and the others are
      // drawn as the screen shows them.
      const middle = 300 * 300 * 4;
      final shown = await imageOn(200, past: false);
      final whole = await imageOn(600, copies: false);
      final image = await imageOn(200);
      expect(
        largestDifference(image.sublist(0, middle), shown.sublist(0, middle)),
        0,
      );
      expect(
        largestDifference(image.sublist(middle), whole.sublist(middle)),
        lessThanOrEqualTo(2),
      );
    }, skip: skipProperGlassTests);
  }
}
