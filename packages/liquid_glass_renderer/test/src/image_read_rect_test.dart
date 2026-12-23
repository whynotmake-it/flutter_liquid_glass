@Tags(['composer'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_plan_site.dart';

import 'shared.dart';

// Run with `flutter test --enable-impeller --enable-flutter-gpu`.
//
// Glass that reads a held image paints over the whole of the copy, a rect
// that stays while the image is held. Painted over the glass's own frame, it
// grew and shrank as shapes came and went, and a Pixel 6a read the image a
// fraction of a pixel aside for each size: glass far from the change stood
// a level or more off until the next. The host samples alike at any size,
// so it checks the rect.

// A mark far from the glass that changes every frame, so frames keep coming
// while the glass holds still and its read can buy an image.
class _Tick extends CustomPainter {
  _Tick(this.frame) : super(repaint: frame);

  final ValueNotifier<int> frame;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()..color = Color(0xFF000000 | frame.value * 4099 & 0xFFFFFF),
  );

  @override
  bool shouldRepaint(_Tick oldDelegate) => false;
}

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 3, size.height),
        Paint()..color = const Color(0xFFFFD040),
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}

Widget _scene(int shapes, ValueNotifier<int> frame) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(painter: _Stripes()),
      Positioned(
        right: 4,
        bottom: 4,
        width: 8,
        height: 8,
        child: RepaintBoundary(child: CustomPaint(painter: _Tick(frame))),
      ),
      LiquidGlassLayer(
        child: LiquidGlassBlendGroup(
          child: Stack(
            children: [
              for (final (index, spot) in const [
                Offset(20, 20),
                Offset(82, 20),
                Offset(144, 20),
                Offset(144, 82),
              ].take(shapes).indexed)
                Positioned(
                  key: ValueKey(index),
                  left: spot.dx,
                  top: spot.dy,
                  child: const LiquidGlass(
                    shape: LiquidRoundedSuperellipse(radius: 24),
                    child: SizedBox.square(dimension: 48),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  ),
);

void main() {
  testWidgets('glass over a held image paints the same rect as its shapes '
      'come and go', (tester) async {
    debugLiquidGlassReadsCopies = true;
    useView(tester, const Size(400, 240) * 2.625, pixelRatio: 2.625);
    final frame = ValueNotifier(0);
    addTearDown(frame.dispose);
    Future<void> next() async {
      frame.value++;
      await tester.pump(const Duration(milliseconds: 16));
    }

    await tester.pumpWidget(_scene(4, frame));
    for (var i = 0; i < 30; i++) {
      await next();
    }
    final held = glassLayerOf(tester).debugImageCopy;
    final rect = glassLayerOf(tester).debugImageRect;
    expect(held, isNotNull);
    expect(rect, isNotNull);
    await tester.pumpWidget(_scene(3, frame));
    var compared = 0;
    for (var i = 0; i < 10; i++) {
      await next();
      if (!identical(glassLayerOf(tester).debugImageCopy?.image, held!.image)) {
        continue;
      }
      expect(glassLayerOf(tester).debugImageRect, rect);
      compared++;
    }
    expect(compared, greaterThan(0));
  }, skip: skipProperGlassTests);
}
