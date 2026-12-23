import 'dart:math';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/capturing_view.dart';

const _size = Size(420, 240);
const _dpr = 2.625;
const _background = Color(0xFF2080D0);

Widget _scene(CapturingView view, Widget child) => View(
  view: view,
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: _size, devicePixelRatio: _dpr),
      child: GlassScope(
        renderer: const LiquidGlassRenderer(),
        child: ColoredBox(color: _background, child: child),
      ),
    ),
  ),
);

Widget _page(CapturingView view, List<Rect> rects) => _scene(
  view,
  Stack(
    children: [
      for (final rect in rects)
        Positioned.fromRect(
          rect: rect,
          child: const GlassSurface(
            shape: LiquidRoundedSuperellipse(radius: 16),
            glass: Glass.clear(),
            child: SizedBox.expand(),
          ),
        ),
    ],
  ),
);

int _strayPixels(RgbaPixels pixels, List<Rect> glass) {
  final outside = [for (final rect in glass) rect.inflate(4)];
  var strays = 0;
  for (var y = 0; y < pixels.height; y += 3) {
    for (var x = 0; x < pixels.width; x += 3) {
      final point = Offset(x / _dpr, y / _dpr);
      if (outside.any((rect) => rect.contains(point))) continue;
      final pixel = pixels.rgbaAt(x, y);
      final off =
          (pixel.r - 0x20).abs() +
          (pixel.g - 0x80).abs() +
          (pixel.b - 0xD0).abs();
      if (off > 30) strays++;
    }
  }
  return strays;
}

void main() {
  // A shape that resizes takes textures its earlier sizes drew into. What they
  // held must not reach the screen, as streaks past the shape.
  testWidgets('glass that resizes draws nothing past its shape', (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _size,
      pixelRatio: _dpr,
    );
    for (var w = 60.0; w <= 380; w += 27.4) {
      for (var h = 40.0; h <= 170; h += 7.3) {
        final rect = Rect.fromLTWH(20, 30, w, h);
        await tester.pumpWidget(_page(view, [rect]), wrapWithView: false);
        await tester.pump();
        await tester.pump();
        final pixels = await view.pixels();
        expect(
          _strayPixels(pixels, [rect]),
          0,
          reason: 'glass at $rect',
        );
      }
    }
  }, skip: skipWithoutCopies);
  testWidgets('glass that jumps around draws nothing past its shapes', (
    tester,
  ) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _size,
      pixelRatio: _dpr,
    );
    final random = Random(7);
    Rect anywhere() {
      final width = 30 + random.nextDouble() * 200;
      final height = 30 + random.nextDouble() * 120;
      return Rect.fromLTWH(
        random.nextDouble() * (_size.width - width),
        random.nextDouble() * (_size.height - height),
        width,
        height,
      );
    }

    for (var frame = 0; frame < 80; frame++) {
      final rects = [
        for (var i = 0; i < 1 + random.nextInt(4); i++) anywhere(),
      ];
      await tester.pumpWidget(_page(view, rects), wrapWithView: false);
      await tester.pump();
      final pixels = await view.pixels();
      expect(
        _strayPixels(pixels, rects),
        0,
        reason: 'frame $frame, glass at $rects',
      );
    }
  }, skip: skipWithoutCopies);

  // The glass and the box of a tile move in one layout: the body stays where
  // it is drawn while the box lands elsewhere, not at the box with its old
  // size.
  testWidgets('glass following a layout moves with its box', (tester) async {
    await tester.runAsync(precacheGlass);
    final view = CapturingView(
      tester,
      logicalSize: _size,
      pixelRatio: _dpr,
    );
    final layout = LayoutMotion();
    const id = ValueKey('tile');
    final frame = layout.select((motion) {
      const shape = LiquidRoundedSuperellipse(radius: 16);
      final box = motion.laidOut(id);
      if (box == null) return const GlassFrame(shape: shape);
      return GlassFrame(
        shape: shape,
        rect: motion.item(id).rect.shift(-box.topLeft),
      );
    });
    Widget page({required bool far}) => _scene(
      view,
      MotionLayout(
        motion: layout,
        layoutBuilder: (context, children) => Align(
          alignment: far ? Alignment.bottomRight : Alignment.topLeft,
          child: children.single,
        ),
        children: [
          SizedBox(
            key: id,
            width: 120,
            height: 60,
            child: Builder(
              builder: (context) {
                MotionLayout.adoptItemOf(context);
                return GlassSurface.live(
                  frame: frame,
                  glass: const Glass.clear(),
                  child: const SizedBox.expand(),
                );
              },
            ),
          ),
        ],
      ),
    );

    await tester.pumpWidget(page(far: false), wrapWithView: false);
    await tester.pumpMotionFrames(5);
    withSpring(Spring.snappy, () {});
    await tester.pumpWidget(page(far: true), wrapWithView: false);
    final pixels = await view.pixels();
    expect(
      _strayPixels(pixels, const [
        Rect.fromLTWH(0, 0, 130, 70),
      ]),
      0,
    );
  }, skip: skipWithoutCopies);
}
