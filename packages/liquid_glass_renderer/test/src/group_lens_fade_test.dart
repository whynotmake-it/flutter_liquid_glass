import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'shared.dart';

// Run with `flutter test --enable-impeller --enable-flutter-gpu`.
//
// A blend group's glass takes one lens, sized by its smallest shape
// (ShapeSet.lensOf). A shape that starts to show in the group, as an island
// growing out of its neighbour does from a fifth of its size, must not take
// the lens of every other shape of the group down at once: the whole group
// would change its look for a frame and come back as the shape grows.

const _dpr = 3.0;
const _scene = Size(240, 160);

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

Widget _shape(double left, double top, double size, {double shows = 1}) =>
    Positioned(
      left: left + (48 - size) / 2,
      top: top + (48 - size) / 2,
      child: LiquidGlassVisibility(
        visibility: shows,
        child: LiquidGlass(
          shape: const LiquidRoundedSuperellipse(radius: 24),
          child: SizedBox.square(dimension: size),
        ),
      ),
    );

// Three 48 pt shapes in one blend group and, where [newcomer] shows, a
// fourth of 42 pt far from the first.
Widget _group({double? newcomer}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(painter: _Stripes()),
      LiquidGlassLayer(
        child: LiquidGlassBlendGroup(
          child: Stack(
            children: [
              _shape(10, 10, 48),
              _shape(72, 10, 48),
              _shape(134, 10, 48),
              if (newcomer != null) _shape(134, 72, 42, shows: newcomer),
            ],
          ),
        ),
      ),
    ],
  ),
);

// The mean over the first shape's box of the largest channel difference.
double _firstShapeDiff(RgbaImage a, RgbaImage b) {
  var sum = 0;
  var count = 0;
  for (var y = (10 * _dpr).toInt(); y < (58 * _dpr).toInt(); y++) {
    for (var x = (10 * _dpr).toInt(); x < (58 * _dpr).toInt(); x++) {
      final i = (y * a.width + x) * 4;
      var most = 0;
      for (var c = 0; c < 3; c++) {
        final d = (a.bytes[i + c] - b.bytes[i + c]).abs();
        if (d > most) most = d;
      }
      sum += most;
      count++;
    }
  }
  return sum / count;
}

void main() {
  testWidgets('a smaller shape that barely shows leaves the lens of its '
      'blend group as it was', (tester) async {
    useView(tester, _scene * _dpr, pixelRatio: _dpr);
    final alone = await pumpViewImage(tester, _group());
    final barely = await pumpViewImage(tester, _group(newcomer: 0.01));
    final shown = await pumpViewImage(tester, _group(newcomer: 1));
    // Fully shown, the smaller shape sizes the lens of the whole group: the
    // first shape, far from it, bends the stripes less.
    expect(_firstShapeDiff(alone, shown), greaterThan(3));
    // Showing a hundredth of itself, it moves the lens by a hundredth.
    expect(_firstShapeDiff(alone, barely), lessThan(0.2));
  }, skip: skipProperGlassTests);

  testWidgets('the lens settles on the smallest shape once the shapes show '
      'alike', (tester) async {
    useView(tester, _scene * _dpr, pixelRatio: _dpr);
    await pumpViewImage(tester, _group(newcomer: 0.5));
    final settled = await pumpViewImage(tester, _group(newcomer: 1));
    await tester.pumpWidget(const SizedBox());
    final fresh = await pumpViewImage(tester, _group(newcomer: 1));
    expect(_firstShapeDiff(settled, fresh), lessThan(0.05));
  }, skip: skipProperGlassTests);
}
