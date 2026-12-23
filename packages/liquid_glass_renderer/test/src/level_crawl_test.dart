@Tags(['composer', 'macos_pixels'])
library;

import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_plan_site.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';

const _pixelRatio = 3.0;

// Rows of short white strokes, the marks of text, moved down by [shift]
// device pixels.
class _Text extends CustomPainter {
  const _Text(this.shift);

  final int shift;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF000000),
    );
    final random = Random(3);
    final paint = Paint()..color = const Color(0xCCFFFFFF);
    final down = shift / _pixelRatio;
    for (var y = -20.0; y < size.height; y += 9) {
      var x = random.nextDouble() * 6;
      while (x < size.width) {
        final width = 4 + random.nextDouble() * 26;
        canvas.drawRect(
          Rect.fromLTWH(
            x,
            y + down + random.nextDouble() * 2,
            width,
            2 + random.nextDouble() * 4,
          ),
          paint,
        );
        x += width + 3 + random.nextDouble() * 8;
      }
    }
  }

  @override
  bool shouldRepaint(_Text oldDelegate) => oldDelegate.shift != shift;
}

const _key = ValueKey('screen');

Widget _scene(int shift, Rect glass, GlassOptics optics) => Directionality(
  textDirection: TextDirection.ltr,
  child: RepaintBoundary(
    key: _key,
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _Text(shift))),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: RawGlassLayer(
              settings: optics,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: glass,
                    child: const RawGlass(
                      shape: LiquidRoundedSuperellipse(radius: 34),
                      appearance: GlassAppearance(
                        colorModel: Ios27RegularLook(
                          brightness: Brightness.dark,
                        ),
                      ),
                      child: SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

Future<RgbaImage> _shot(
  WidgetTester tester,
  int shift,
  Rect glass,
  GlassOptics optics,
) async {
  await tester.pumpWidget(_scene(shift, glass, optics));
  await tester.pump();
  return boundaryImage(tester, find.byKey(_key), pixelRatio: _pixelRatio);
}

// How far, in channel levels, the face of [glass] lies after each of 24
// steps of a device pixel the text moves under it from the first face moved
// as far, every pixel of every step, sorted; [share] is the copy's.
Future<List<int>> _crawl(
  WidgetTester tester,
  Rect glass,
  GlassOptics optics, {
  required int share,
}) async {
  useView(
    tester,
    glass.inflate(10).size * _pixelRatio,
    pixelRatio: _pixelRatio,
  );
  debugLiquidGlassReadsCopies = true;
  copyIntoImages();
  final still = await _shot(tester, 0, glass, optics);
  final place = glassLayerOf(tester).debugImageCopy!.place;
  expect(place.share, share);
  expect(place.levels, isNotNull);
  const steps = 24;
  final inside = glass.deflate(min(24, glass.shortestSide / 2 - 6));
  final left = (inside.left * _pixelRatio).round();
  final right = (inside.right * _pixelRatio).round();
  final top = (inside.top * _pixelRatio).round() + steps;
  final bottom = (inside.bottom * _pixelRatio).round();
  final apart = <int>[];
  for (var shift = 1; shift <= steps; shift++) {
    final moved = await _shot(tester, shift, glass, optics);
    for (var y = top; y < bottom; y++) {
      for (var x = left; x < right; x++) {
        apart.add((moved.rgbaAt(x, y).r - still.rgbaAt(x, y - shift).r).abs());
      }
    }
  }
  return apart..sort();
}

void main() {
  // NEAR: a level's cells lie on the screen's grid, so a page moving by parts
  // of a cell under the glass moves its blur along only as far as the tent
  // each cell averages by smooths the cells' grid. Over these rows of strokes
  // under a dark panel read from a copy at a quarter of its pixels, the face
  // after each of 24 steps of a device pixel lies from the first face moved
  // as far 0.6 channel levels on average, 3 at the 99th percentile and at
  // most 5; with tents of one stride it lay 1.8, 8 and 15 off, in a grid of
  // the coarse levels' cells.
  testWidgets(
    'text moving under a panel of glass by parts of a level cell moves '
    'its blur along',
    (tester) async {
      final apart = await _crawl(
        tester,
        const Rect.fromLTWH(10, 10, 180, 180),
        const GlassOptics.ios27Regular(),
        share: 4,
      );
      expect(apart[(apart.length * 0.99).floor()], lessThanOrEqualTo(4));
      expect(apart.last, lessThanOrEqualTo(8));
    },
    skip: skipProperGlassTests,
  );

  // NEAR: a small blur shows the levels' cells at least as much as a large
  // one, so the levels glass reads keep their tents of two strides however
  // little it blurs. A bar of glass blurring by 3 logical pixels, as a scroll
  // edge's band does, reads levels 2 and 3 of a copy at half its pixels; over
  // the same moving strokes its face lies 1.7 channel levels off on average,
  // 6 at the 99th percentile and at most 9. With tents of one and a half
  // strides it lay 2.8, 10 and 13 off, with one 3.7, 14 and 19.
  testWidgets(
    'text moving under a bar of glass that blurs a little moves its blur '
    'along',
    (tester) async {
      final apart = await _crawl(
        tester,
        const Rect.fromLTWH(10, 10, 300, 60),
        const GlassOptics.ios27Regular(blur: 3),
        share: 2,
      );
      expect(apart[(apart.length * 0.99).floor()], lessThanOrEqualTo(7));
      expect(apart.last, lessThanOrEqualTo(11));
    },
    skip: skipProperGlassTests,
  );
}
