import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'shared.dart';

// Run with `flutter test --enable-impeller --enable-flutter-gpu`.
//
// Glass that fades over other glass of its layer, as a bar's search field
// does over the back button that comes in, must take no more from it than it
// shows itself. The layer draws one glass a pixel, the deepest there: a wide
// capsule that had all but gone took the whole button with it, and the
// button came back at once in the frame the capsule left the tree.

const _dpr = 3.0;
const _scene = Size(240, 80);
const _button = Rect.fromLTWH(28, 18, 44, 44);
const _field = Rect.fromLTWH(18, 16, 200, 48);

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF3366CC),
    );
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 6, size.height),
        Paint()..color = const Color(0xFFFFD040),
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}

Widget _glass(Rect rect, double shows) => Positioned.fromRect(
  rect: rect,
  child: LiquidGlassVisibility(
    visibility: shows,
    child: const LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 24),
      child: SizedBox.expand(),
    ),
  ),
);

Widget _overlap({
  double? button,
  double? field,
  bool fieldFirst = true,
  bool fake = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: LiquidGlassTheme(
    data: LiquidGlassThemeData(
      fallback: fake
          ? LiquidGlassFallback.always
          : LiquidGlassFallback.whereWeak,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _Stripes()),
        LiquidGlassLayer(
          child: Stack(
            children: [
              if (field != null && fieldFirst) _glass(_field, field),
              if (button != null) _glass(_button, button),
              if (field != null && !fieldFirst) _glass(_field, field),
            ],
          ),
        ),
      ],
    ),
  ),
);

// The mean and the most, over the pixels of [box], of the largest channel
// difference.
({double mean, int most}) _diff(RgbaImage a, RgbaImage b, Rect box) {
  var sum = 0;
  var count = 0;
  var most = 0;
  for (var y = (box.top * _dpr).toInt(); y < box.bottom * _dpr; y++) {
    for (var x = (box.left * _dpr).toInt(); x < box.right * _dpr; x++) {
      final i = (y * a.width + x) * 4;
      var pixel = 0;
      for (var c = 0; c < 3; c++) {
        final d = (a.bytes[i + c] - b.bytes[i + c]).abs();
        if (d > pixel) pixel = d;
      }
      sum += pixel;
      count++;
      if (pixel > most) most = pixel;
    }
  }
  return (mean: sum / count, most: most);
}

void main() {
  for (final fake in [false, true]) {
    final glass = fake ? 'fake glass' : 'glass';
    for (final fieldFirst in [true, false]) {
      final order = fieldFirst ? 'under' : 'over';

      testWidgets('$glass that has all but gone $order other glass of its '
          'layer leaves it as it is, its outline included', (tester) async {
        await tester.runAsync(precacheLiquidGlass);
        useView(tester, _scene * _dpr, pixelRatio: _dpr);
        final alone = await pumpViewImage(
          tester,
          _overlap(button: 1, fake: fake),
        );
        final nearlyGone = await pumpViewImage(
          tester,
          _overlap(
            button: 1,
            field: 0.002,
            fieldFirst: fieldFirst,
            fake: fake,
          ),
        );
        expect(
          _diff(alone, nearlyGone, _button.inflate(4)).most,
          lessThanOrEqualTo(3),
        );
      }, skip: skipProperGlassTests);
    }
  }

  for (final fieldFirst in [true, false]) {
    final order = fieldFirst ? 'under' : 'over';

    testWidgets('glass that is there keeps its face while other glass of its '
        'layer fades $order it', (tester) async {
      await tester.runAsync(precacheLiquidGlass);
      useView(tester, _scene * _dpr, pixelRatio: _dpr);
      final bare = await pumpViewImage(tester, _overlap());
      final alone = await pumpViewImage(tester, _overlap(button: 1));
      final face = _button.deflate(14);
      expect(_diff(bare, alone, face).mean, greaterThan(20));
      for (final field in [0.9, 0.5, 0.1]) {
        final fading = await pumpViewImage(
          tester,
          _overlap(button: 1, field: field, fieldFirst: fieldFirst),
        );
        expect(
          _diff(alone, fading, face).most,
          lessThanOrEqualTo(3),
          reason: 'the field at $field',
        );
      }
    }, skip: skipProperGlassTests);
  }

  testWidgets('one glass fades into another it overlaps without a step', (
    tester,
  ) async {
    await tester.runAsync(precacheLiquidGlass);
    useView(tester, _scene * _dpr, pixelRatio: _dpr);
    RgbaImage? last;
    const steps = 50;
    for (var i = 0; i <= steps; i++) {
      final button = i / steps;
      final image = await pumpViewImage(
        tester,
        _overlap(button: button, field: 1 - button),
      );
      if (last != null) {
        expect(
          _diff(last, image, _field.inflate(4)).mean,
          lessThan(2.5),
          reason: 'from ${(i - 1) / steps} to $button',
        );
      }
      last = image;
    }
  }, skip: skipProperGlassTests);
}
