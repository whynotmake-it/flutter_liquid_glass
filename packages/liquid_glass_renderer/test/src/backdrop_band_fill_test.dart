// Run with `flutter test --enable-impeller`: the band blurs from its copy's
// levels or from Impeller's blurs of the backdrop, which only Impeller draws.
//
// A band with no fade, saturation or lightening shows what lies under it
// blurred and filled, so its pixels follow the law alone: the blur narrows
// as the mask falls, the fill moves each channel toward it by one amount
// where the fill is lighter and by another where it is darker, then covers
// the result, and nothing past the band reaches either.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'hosted_band.dart';

import 'shared.dart';

const _dpr = 3.0;
const _size = 300.0;
const _band = 116.0;
const _step = 150.0;
const _dark = Color(0xFF404040);
const _light = Color(0xFFC0C0C0);

// iOS 27's hard band of radius 2: its sigma, and the share of it the blur
// keeps where the mask is at 0, 1/4, 1/2 and 3/4.
const _sigma = 3.835;
const _taper = LiquidGlassFrostTaper(
  atZero: 0,
  atQuarter: 0.2714,
  atHalf: 0.4631,
  atThreeQuarters: 0.7473,
);
const _floor = 0.25;
const _fill = LiquidGlassFrostFill(
  sigma: 30.2,
  lighten: 0.6,
  darken: 0.4,
  cover: 0.25,
);
const _fillOnly = LiquidGlassFrostFill(
  sigma: 30.2,
  lighten: 0,
  darken: 0,
  cover: 1,
);

LiquidGlassFrostBand _hard(LiquidGlassFrostFill fill) =>
    LiquidGlassFrostBand.hard(
      sigma: _sigma,
      edge: AxisDirection.up,
      fadeColor: const Color(0x00000000),
      lineColor: const Color(0x00000000),
      saturation: 1,
      lighten: 0,
      frostStart: 62 / _band,
      frostFloor: _floor,
      taper: _taper,
      fill: fill,
    );

LiquidGlassFrostBand _soft(LiquidGlassFrostFill fill) =>
    LiquidGlassFrostBand.soft(
      sigma: _sigma,
      edge: AxisDirection.up,
      fadeColor: const Color(0x00000000),
      fadeStart: 0.5,
      taper: _taper,
      fill: fill,
    );

enum _Page {
  // A step from dark to light at [_step].
  step,

  // Light all over.
  light,

  // Light but for dark from the band's bottom down.
  darkBelow,

  // Cells of many grays.
  checker,
}

class _Content extends CustomPainter {
  const _Content(this.page);

  final _Page page;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _light);
    if (page == _Page.checker) {
      for (var y = 0; y < 15; y++) {
        for (var x = 0; x < 15; x++) {
          final v = ((x * 7 + y * 13) * 37) % 200 + 30;
          canvas.drawRect(
            Rect.fromLTWH(x * 20.0, y * 20.0, 20, 20),
            Paint()..color = Color.fromARGB(255, v, (v * 3) % 256, 255 - v),
          );
        }
      }
      return;
    }
    final dark = switch (page) {
      _Page.step => Rect.fromLTRB(0, 0, _step, size.height),
      _Page.light || _Page.checker => null,
      _Page.darkBelow => Rect.fromLTRB(0, _band, size.width, size.height),
    };
    if (dark != null) canvas.drawRect(dark, Paint()..color = _dark);
  }

  @override
  bool shouldRepaint(_Content old) => old.page != page;
}

// Glass near the band's bottom that blurs nothing, which the band joins:
// the read of the two reaches past the band's bottom.
class _Glass extends StatelessWidget {
  const _Glass([this.settings = const LiquidGlassSettings.ios27Clear()]);

  final LiquidGlassSettings settings;

  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: settings,
    child: const LiquidGlass(
      shape: LiquidRoundedSuperellipse(radius: 22),
      child: SizedBox.expand(),
    ),
  );
}

const _glass = Rect.fromLTWH(200, 64, 44, 44);

const _key = ValueKey('page');

// The gray of every pixel of the page with [band] over its top, read from
// copies where [copies], else from the backdrop.
Future<Float64List> _drawn(
  WidgetTester tester,
  LiquidGlassFrostBand band, {
  required bool copies,
  _Page page = _Page.step,
  bool glass = false,
  double dpr = _dpr,
  LiquidGlassSettings? glassSettings,
  Rect glassRect = _glass,
}) async {
  useView(tester, Size(_size * dpr, _size * dpr), pixelRatio: dpr);
  debugLiquidGlassReadsCopies = copies;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _Content(page)),
          ),
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            height: band is LiquidGlassSoftFrostBand ? 156 : _band,
            child: HostedBand(band),
          ),
          if (glass)
            Positioned.fromRect(
              rect: glassRect,
              child: glassSettings == null
                  ? const _Glass()
                  : _Glass(glassSettings),
            ),
        ],
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  final layer = tester.layers
      .whereType<LiquidGlassBackdropFilterLayer>()
      .single;
  expect(layer.serves, copies);
  final image = await boundaryImage(tester, find.byKey(_key), pixelRatio: dpr);
  final bytes = image.bytes;
  final out = Float64List(image.width * image.height);
  for (var i = 0; i < out.length; i++) {
    out[i] = (bytes[i * 4] + bytes[i * 4 + 1] + bytes[i * 4 + 2]) / 3;
  }
  return out;
}

const _width = 900;

// How far, in points, the step spreads over the point rows from [from] to
// [to]: the root of the second moment of its slope, [reach] points either
// side of it.
double _spread(Float64List gray, double from, double to, double reach) {
  final left = ((_step - reach) * _dpr).round();
  final right = ((_step + reach) * _dpr).round();
  final rows = [for (var y = (from * _dpr).round(); y < to * _dpr; y++) y];
  double column(int x) =>
      rows.fold<double>(0, (sum, y) => sum + gray[y * _width + x]) /
      rows.length;
  var mass = 0.0;
  var first = 0.0;
  var second = 0.0;
  for (var x = left; x < right; x++) {
    final slope = column(x + 1) - column(x);
    final middle = x + 1.0;
    mass += slope;
    first += slope * middle;
    second += slope * middle * middle;
  }
  final mean = first / mass;
  return math.sqrt(second / mass - mean * mean) / _dpr;
}

void main() {
  setUp(() {
    final copies = debugLiquidGlassReadsCopies;
    addTearDown(() => debugLiquidGlassReadsCopies = copies);
  });

  for (final copies in [true, false]) {
    final from = copies ? 'a copy' : 'the backdrop';

    testWidgets(
      'a band read from $from blurs by its sigma where its mask is '
      'whole and by its taper at its floor',
      (tester) async {
        final gray = await _drawn(
          tester,
          _hard(LiquidGlassFrostFill.none),
          copies: copies,
        );
        expect(
          _spread(gray, 3, 58, 6 * _sigma),
          moreOrLessEquals(_sigma, epsilon: 0.06 * _sigma),
        );
        const keyline = _sigma * 0.2714;
        expect(
          _spread(gray, 112, 115, 6 * keyline),
          moreOrLessEquals(keyline, epsilon: 0.08 * keyline),
        );
      },
      skip: !ui.ImageFilter.isShaderFilterSupported,
      tags: copies ? 'composer' : null,
    );

    for (final soft in [false, true]) {
      final kind = soft ? 'soft' : 'hard';
      testWidgets(
        'a $kind band read from $from moves each channel toward its '
        'fill by one amount where the fill is lighter and by another where '
        'it is darker, then covers it',
        (tester) async {
          final band = soft ? _soft : _hard;
          final blurred = await _drawn(
            tester,
            band(LiquidGlassFrostFill.none),
            copies: copies,
          );
          final fill = await _drawn(tester, band(_fillOnly), copies: copies);
          final drawn = await _drawn(tester, band(_fill), copies: copies);
          // Where the mask is whole, a channel moves 0.6 + 0.25 - 0.6 x 0.25
          // of the way where the fill is lighter, 0.4 + 0.25 - 0.4 x 0.25
          // where it is darker.
          var checked = 0;
          for (var y = 10 * 3; y < 50 * 3; y += 3) {
            for (var x = 0; x < _width; x++) {
              final i = y * _width + x;
              final c = blurred[i];
              final f = fill[i];
              if ((f - c).abs() < 12) continue;
              final w = f > c ? 0.7 : 0.55;
              expect(
                drawn[i],
                moreOrLessEquals(c + (f - c) * w, epsilon: 2),
                reason: 'at ($x, $y): blurred $c, fill $f',
              );
              checked++;
            }
          }
          expect(checked, greaterThan(1000));
        },
        skip: !ui.ImageFilter.isShaderFilterSupported,
        tags: copies ? 'composer' : null,
      );
    }

    testWidgets(
      'nothing past a band read from $from reaches its blur or its '
      'fill',
      (tester) async {
        for (final band in [
          _hard(_fillOnly),
          _hard(LiquidGlassFrostFill.none),
        ]) {
          final light = await _drawn(
            tester,
            band,
            copies: copies,
            page: _Page.light,
          );
          final darkBelow = await _drawn(
            tester,
            band,
            copies: copies,
            page: _Page.darkBelow,
          );
          var most = 0.0;
          var at = Offset.zero;
          for (var i = 0; i < (_band * _dpr).floor() * _width; i++) {
            final delta = (light[i] - darkBelow[i]).abs();
            if (delta > most) {
              most = delta;
              at = Offset((i % _width) / _dpr, (i ~/ _width) / _dpr);
            }
          }
          expect(most, lessThanOrEqualTo(1), reason: '$band at $at');
        }
      },
      skip: !ui.ImageFilter.isShaderFilterSupported,
      tags: copies ? 'composer' : null,
    );
  }

  // Glass over a band shows the band under it, filled: clear glass inside
  // the band draws it beside itself and mixes its fill in under itself,
  // regular glass of a control's size, which fills of its own, draws all of
  // the band under itself, and glass that blurs, or lies past the band's
  // edge, reads the band filled in its copy.
  for (final (glass, settings, top, soft, joins, near, why) in [
    (
      'clear',
      const LiquidGlassSettings.ios27Clear(),
      30.0,
      false,
      true,
      2.5,
      '',
    ),
    (
      'clear',
      const LiquidGlassSettings.ios27Clear(),
      30.0,
      true,
      true,
      2.5,
      '',
    ),
    (
      'clear',
      const LiquidGlassSettings.ios27Clear(),
      96.0,
      false,
      false,
      1.0,
      '',
    ),
    (
      'clear',
      const LiquidGlassSettings.ios27Clear(),
      96.0,
      true,
      true,
      3.0,
      "NEAR: the glass takes the band's mask at its middle row, where the "
          'mask falls across it: 2.66 levels apart on average, 1.87 with no '
          'fill.',
    ),
    (
      'regular',
      const LiquidGlassSettings.ios27Regular(),
      30.0,
      false,
      true,
      3.5,
      "NEAR: the glass fills from the band drawn over its fill level, the "
          "backdrop read from Impeller's blurs: 2.43 levels apart on "
          'average.',
    ),
    (
      'regular',
      const LiquidGlassSettings.ios27Regular(),
      30.0,
      true,
      true,
      3.5,
      "NEAR: the glass fills from the band drawn over its fill level, the "
          "backdrop read from Impeller's blurs: 2.48 levels apart on "
          'average.',
    ),
  ]) {
    final kind = soft ? 'soft' : 'hard';
    testWidgets(
      '$glass glass at $top over a $kind band shows the band '
      'filled under it as the backdrop read does',
      (tester) async {
        final rect = Rect.fromLTWH(200, top, 44, 44);
        final band = soft ? _soft(_fill) : _hard(_fill);
        final copied = await _drawn(
          tester,
          band,
          copies: true,
          page: _Page.checker,
          glass: true,
          glassSettings: settings,
          glassRect: rect,
        );
        expect(
          tester.layers
              .whereType<LiquidGlassBackdropFilterLayer>()
              .single
              .drawsGroup,
          joins,
        );
        final read = await _drawn(
          tester,
          band,
          copies: false,
          page: _Page.checker,
          glass: true,
          glassSettings: settings,
          glassRect: rect,
        );
        final under = rect.deflate(6);
        var sum = 0.0;
        var count = 0;
        for (var i = 0; i < copied.length; i++) {
          if (!under.contains(
            Offset((i % _width) / _dpr, (i ~/ _width) / _dpr),
          )) {
            continue;
          }
          sum += (copied[i] - read[i]).abs();
          count++;
        }
        expect(sum / count, lessThan(near), reason: why);
      },
      skip: !ui.ImageFilter.isShaderFilterSupported,
      tags: 'composer',
    );
  }

  // The band and the glass read one copy, which holds what lies past the
  // band's bottom for the glass; around the glass the band draws from the
  // levels that copy carries.
  for (final dpr in [3.0, 2.625]) {
    testWidgets(
      'nothing past a band that joins the glass over it reaches its '
      'blur or its fill at $dpr',
      (tester) async {
        debugLiquidGlassReadsCopies = true;
        for (final band in [
          _hard(_fillOnly),
          _hard(LiquidGlassFrostFill.none),
        ]) {
          final light = await _drawn(
            tester,
            band,
            copies: true,
            page: _Page.light,
            glass: true,
            dpr: dpr,
          );
          expect(
            tester.layers
                .whereType<LiquidGlassBackdropFilterLayer>()
                .single
                .drawsGroup,
            isTrue,
          );
          final darkBelow = await _drawn(
            tester,
            band,
            copies: true,
            page: _Page.darkBelow,
            glass: true,
            dpr: dpr,
          );
          final width = math.sqrt(light.length).round();
          final glass = _glass.inflate(4);
          var most = 0.0;
          var at = Offset.zero;
          for (var i = 0; i < (_band * dpr).floor() * width; i++) {
            final point = Offset((i % width) / dpr, (i ~/ width) / dpr);
            if (glass.contains(point)) continue;
            final delta = (light[i] - darkBelow[i]).abs();
            if (delta > most) {
              most = delta;
              at = point;
            }
          }
          expect(most, lessThanOrEqualTo(1), reason: '$band at $at');
        }
      },
      skip: !ui.ImageFilter.isShaderFilterSupported,
      tags: 'composer',
    );
  }
}
