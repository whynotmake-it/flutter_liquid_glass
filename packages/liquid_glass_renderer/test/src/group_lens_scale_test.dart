import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'shared.dart';

// Run with `flutter test --enable-impeller --enable-flutter-gpu`.
//
// A blend group sizes the lens of all its glass by its smallest shape as
// laid out, as an iOS 27 container sizes its recipe by its elements'
// frames. A shape that pulses, grows or leaves on a scale of its body
// changes only its own outline: glass far from it must not move at all.

const _dpr = 3.0;
const _size = Size(240, 160);

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF3366CC),
    );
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

const _island = LiquidRoundedSuperellipse(radius: 24);

Widget _shape(double left, double top) => Positioned(
  left: left,
  top: top,
  child: const LiquidGlass(
    shape: _island,
    child: SizedBox.square(dimension: 48),
  ),
);

// Three 48 pt shapes in one blend group, and a fourth of [fourth] pt far
// from the first, centered where a 48 pt one would lie, drawn at [scale] of
// its body or at [rect] resting at [resting], in the group or on its own.
Widget _scene(
  double scale, {
  bool grouped = true,
  double fourth = 48,
  Rect? rect,
  Size? resting,
}) {
  final pulsing = Positioned(
    left: 134 + (48 - fourth) / 2,
    top: 72 + (48 - fourth) / 2,
    child: LiquidGlass.live(
      frame: ValueNotifier(
        LiquidGlassShapeFrame(
          shape: _island,
          rect: rect,
          scaleX: scale,
          scaleY: scale,
          restingSize: resting,
        ),
      ),
      child: SizedBox.square(dimension: fourth),
    ),
  );
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _Stripes()),
        LiquidGlassLayer(
          child: Stack(
            children: [
              LiquidGlassBlendGroup(
                child: Stack(
                  children: [
                    _shape(10, 10),
                    _shape(72, 10),
                    _shape(134, 10),
                    if (grouped) pulsing,
                  ],
                ),
              ),
              if (!grouped) pulsing,
            ],
          ),
        ),
      ],
    ),
  );
}

// The most any channel of a pixel in [box] differs between [a] and [b].
int _mostDiff(RgbaImage a, RgbaImage b, Rect box) {
  var most = 0;
  for (var y = (box.top * _dpr).toInt(); y < (box.bottom * _dpr).toInt(); y++) {
    for (
      var x = (box.left * _dpr).toInt();
      x < (box.right * _dpr).toInt();
      x++
    ) {
      final i = (y * a.width + x) * 4;
      for (var c = 0; c < 3; c++) {
        final d = (a.bytes[i + c] - b.bytes[i + c]).abs();
        if (d > most) most = d;
      }
    }
  }
  return most;
}

const _first = Rect.fromLTWH(10, 10, 48, 48);
const _fourth = Rect.fromLTWH(134, 72, 48, 48);

void main() {
  testWidgets('a shape of a blend group that scales its body moves no glass '
      'far from it', (tester) async {
    useView(tester, _size * _dpr, pixelRatio: _dpr);
    final resting = await pumpViewImage(tester, _scene(1));
    for (final scale in [0.945, 0.5, 1.2]) {
      final scaled = await pumpViewImage(tester, _scene(scale));
      expect(_mostDiff(resting, scaled, _fourth), greaterThan(0));
      expect(_mostDiff(resting, scaled, _first), 0, reason: 'scale $scale');
    }
  }, skip: skipProperGlassTests);

  testWidgets('a shape of a blend group that grows into place or leaves '
      'moves no glass far from it', (tester) async {
    useView(tester, _size * _dpr, pixelRatio: _dpr);
    final resting = await pumpViewImage(tester, _scene(1));
    const shrunk = Rect.fromLTWH(19, 19, 10, 10);
    final leaving = await pumpViewImage(tester, _scene(1, rect: shrunk));
    expect(_mostDiff(resting, leaving, _fourth), greaterThan(0));
    expect(_mostDiff(resting, leaving, _first), 0);
    // Resting at its rect's size, it sizes the lens of the whole group.
    final small = await pumpViewImage(
      tester,
      _scene(1, rect: shrunk, resting: shrunk.size),
    );
    expect(_mostDiff(resting, small, _first), greaterThan(3));
  }, skip: skipProperGlassTests);

  testWidgets('glass on its own keeps its lens as large as it is drawn', (
    tester,
  ) async {
    useView(tester, _size * _dpr, pixelRatio: _dpr);
    final halved = await pumpViewImage(tester, _scene(0.5, grouped: false));
    await tester.pumpWidget(const SizedBox());
    final small = await pumpViewImage(
      tester,
      _scene(1, grouped: false, fourth: 24),
    );
    expect(_mostDiff(halved, small, _fourth), lessThanOrEqualTo(4));
  }, skip: skipProperGlassTests);

  testWidgets('a shape of a blend group bends as it is drawn', (tester) async {
    useView(tester, _size * _dpr, pixelRatio: _dpr);
    final halved = await pumpViewImage(tester, _scene(0.5));
    await tester.pumpWidget(const SizedBox());
    final small = await pumpViewImage(tester, _scene(1, fourth: 24));
    expect(_mostDiff(halved, small, _fourth), lessThanOrEqualTo(4));
    // Laid out that small, it sizes the lens of the whole group.
    expect(_mostDiff(halved, small, _first), greaterThan(3));
  }, skip: skipProperGlassTests);
}
