// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the band
// blurs from its copy's levels through a runtime effect, which only Impeller
// draws.
//
// UIKit's pocket law: at each row the band blurs by the spread of its radius
// times its mask, moves each channel toward a wide blur of what lies under
// it, further where that is lighter, then washes toward the background.
// Stripes of 4, 6, 8 and 12 points under it keep as much of their contrast,
// row by row, as under UIKit's band.

import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'support/capturing_view.dart';
import 'support/scroll_edge.dart';

const _dpr = 3.0;
const _width = 440.0;
const _periods = [4.0, 6.0, 8.0, 12.0];
const _groupWidth = 72.0;
const _groupLeft = 12.0;
const _stripesWidth = 48.0;
const _light = Color(0xFFB3B3B3);
const _dark = Color(0xFF4D4D4D);

class const _Content({required final bool flipped}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = flipped ? _dark : _light;
    final dark = Paint()..color = flipped ? _light : _dark;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF808080),
    );
    for (final (i, period) in _periods.indexed) {
      final left = _groupLeft + _groupWidth * i;
      for (var x = 0.0; x < _stripesWidth; x += period) {
        canvas
          ..drawRect(Rect.fromLTWH(left + x, 0, period / 2, size.height), light)
          ..drawRect(
            Rect.fromLTWH(left + x + period / 2, 0, period / 2, size.height),
            dark,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_Content old) => old.flipped != flipped;
}

Widget _page(
  ScrollController controller, {
  required bool hard,
  required bool flipped,
}) => MediaQuery(
  data: const MediaQueryData(
    size: Size(_width, 600),
    devicePixelRatio: _dpr,
    padding: EdgeInsets.only(top: 62),
    viewPadding: EdgeInsets.only(top: 62),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassScope(
      renderer: const LiquidGlassRenderer(),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: _width,
          height: 600,
          child: RepaintBoundary(
            key: scrollEdgePage,
            child: GlassPageScaffold(
              backgroundColor: const Color(0xFFFFFFFF),
              navigationBar: const PreferredSize(
                preferredSize: Size.fromHeight(54),
                child: SizedBox(height: 54),
              ),
              child: GlassContentScroll(
                edgeEffects: GlassScrollEdgeEffects(
                  top: hard
                      ? GlassScrollEdgeEffect.hard
                      : GlassScrollEdgeEffect.soft,
                ),
                child: ListView(
                  controller: controller,
                  children: [
                    SizedBox(
                      height: 2000,
                      child: CustomPaint(
                        painter: _Content(flipped: flipped),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

Future<RgbaPixels> _drawnOnce(
  WidgetTester tester, {
  required bool hard,
  required bool flipped,
}) => scrolledPixels(
  tester,
  (controller) => _page(controller, hard: hard, flipped: flipped),
  offset: 400,
  pixelRatio: _dpr,
);

double _gray(RgbaPixels pixels, int x, int y) {
  final (:r, :g, :b, a: _) = pixels.rgbaAt(x, y);
  return (r + g + b) / 3;
}

// The content drawn both ways round, halved: what the band keeps of it, its
// wash and brightening left out.
final class _Pair(final RgbaPixels a, final RgbaPixels b) {
  double at(int x, int y) => (_gray(a, x, y) - _gray(b, x, y)) / 2;

  // The stripes' contrast over the point rows from [from] to [to], per
  // period, against their own far under the band.
  List<double> stripes(double from, double to) {
    double amplitude(int i, int fromRow, int toRow) {
      var sum = 0.0;
      var count = 0;
      final left = ((_groupLeft + _groupWidth * i) * _dpr).round();
      final right = ((_groupLeft + _groupWidth * i + _stripesWidth) * _dpr)
          .round();
      for (var y = fromRow; y < toRow; y++) {
        for (var x = left; x < right; x++) {
          final d = at(x, y);
          sum += d * d;
          count++;
        }
      }
      return math.sqrt(sum / count);
    }

    return [
      for (var i = 0; i < _periods.length; i++)
        amplitude(i, (from * _dpr).round(), (to * _dpr).round()) /
            amplitude(i, (400 * _dpr).round(), (500 * _dpr).round()),
    ];
  }
}

Future<_Pair> _drawn(WidgetTester tester, {required bool hard}) async {
  tester.view.physicalSize = const Size(_width * _dpr, 600 * _dpr);
  tester.view.devicePixelRatio = _dpr;
  addTearDown(tester.view.reset);
  final a = await _drawnOnce(tester, hard: hard, flipped: false);
  final b = await _drawnOnce(tester, hard: hard, flipped: true);
  return _Pair(a, b);
}

// What UIKit's bands keep of 12 pt stripes at each point row (iOS 27.2
// simulator), against the stripes far from the band, as [_Pair.stripes]
// gives it.
const _iosHard = {
  3: 0.036,
  30: 0.036,
  58: 0.036,
  70: 0.036,
  75: 0.042,
  80: 0.050,
  85: 0.068,
  90: 0.092,
  95: 0.119,
  100: 0.137,
  105: 0.143,
  110: 0.147,
  113: 0.148,
};
const _iosSoft = {
  3: 0.063,
  30: 0.063,
  53: 0.063,
  65: 0.075,
  75: 0.097,
  85: 0.143,
  95: 0.236,
  105: 0.368,
  115: 0.509,
  125: 0.679,
  135: 0.843,
  145: 0.963,
};

// What UIKit's hard band keeps of 8 pt stripes where its mask is whole and
// at 110 pt.
const _iosHardFine = {30: 0.009, 110: 0.123};

// NEAR: the renderer reads the coarser of the two levels it mixes
// bilinearly, where UIKit reads it as a B-spline, and fine texture keeps a
// little more of its contrast: 12 pt stripes keep 0.054 under the hard band
// where UIKit's keep 0.036, 0.074 under the soft band for 0.063, and 8 pt
// stripes 0.023 under the hard band for 0.009.
const _nearMore = 0.025;

// NEAR: where the soft band's mask falls from 115 pt on, UIKit's blur
// damps fine texture more as it narrows: 12 pt stripes keep 0.748 at 125 pt
// where UIKit's keep 0.679, 0.938 at 135 pt for 0.843.
const _nearTail = 0.11;

void _expectProfile(
  _Pair pair,
  Map<int, double> uikit, {
  int period = 3,
  double Function(int row) near = _nearOf,
}) {
  for (final MapEntry(key: row, value: kept) in uikit.entries) {
    expect(
      pair.stripes(row.toDouble(), row + 1.0)[period],
      inInclusiveRange(kept - 0.01, kept + near(row)),
      reason: '${_periods[period].toStringAsFixed(0)} pt stripes at $row pt',
    );
  }
}

double _nearOf(int row) => _nearMore;

void _expectRising(List<List<double>> profile) {
  for (var i = 1; i < profile.length; i++) {
    for (var p = 0; p < _periods.length; p++) {
      expect(
        profile[i][p],
        greaterThanOrEqualTo(profile[i - 1][p] - 0.005),
        reason: 'row $i, ${_periods[p].toStringAsFixed(0)} pt stripes',
      );
    }
  }
}

void main() {
  setUp(() {
    final copies = debugLiquidGlassReadsCopies;
    debugLiquidGlassReadsCopies = true;
    addTearDown(() => debugLiquidGlassReadsCopies = copies);
  });

  testWidgets('under the hard band, stripes keep as much of their contrast '
      "as under UIKit's down to its keyline", (tester) async {
    final pair = await _drawn(tester, hard: true);
    _expectProfile(pair, _iosHard);
    _expectProfile(pair, _iosHardFine, period: 2);
    _expectRising([
      for (final row in _iosHard.keys) pair.stripes(row.toDouble(), row + 1.0),
    ]);
  }, skip: skipWithoutCopies);

  testWidgets('under the soft band, stripes keep as much of their contrast '
      "as under UIKit's and all of it past the band", (tester) async {
    final pair = await _drawn(tester, hard: false);
    _expectProfile(
      pair,
      _iosSoft,
      near: (row) => row < 115 ? _nearMore : _nearTail,
    );
    final ramp = [
      for (final row in [..._iosSoft.keys, 154])
        pair.stripes(row.toDouble(), row + 1.0),
    ];
    _expectRising(ramp);
    for (final kept in ramp.last) {
      expect(kept, closeTo(1, 0.005), reason: 'past the band');
    }
  }, skip: skipWithoutCopies);
}
