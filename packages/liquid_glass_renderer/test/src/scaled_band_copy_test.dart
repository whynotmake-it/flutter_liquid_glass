// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the band
// reads copies, which only Impeller draws.
//
// A scroll edge on a sheet the presentation scales: the band is the one of
// the screen that the scale widens, so a copy serves it, alone or drawn by
// glass over it.
@Tags(['composer'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'hosted_band.dart';
import 'shared.dart';

const _dpr = 2.625;
const _view = Size(200, 160);
const _scale = 0.964;
const _bandHeight = 79.0;
const _button = Rect.fromLTWH(120, 16, 52, 52);
const _key = ValueKey('page');

// A hard band with a pocket fill and a frost that dissolves to a floor, its
// hairline left out: the band's own child draws it a device pixel wide in
// the band's coordinates, which the scale narrows.
LiquidGlassFrostBand _band(double scale) => LiquidGlassFrostBand.hard(
  sigma: 3.835 * scale,
  edge: AxisDirection.up,
  fadeColor: const Color(0x80FFFFFF),
  lineColor: const Color(0x00000000),
  saturation: 1.25,
  lighten: 0.03,
  frostStart: 15 / _bandHeight,
  frostFloor: 0.25,
  taper: const LiquidGlassFrostTaper(
    atZero: 0,
    atQuarter: 0.2714,
    atHalf: 0.4631,
    atThreeQuarters: 0.7473,
  ),
  fill: LiquidGlassFrostFill(
    sigma: 30.2 * scale,
    lighten: 0.6,
    darken: 0.4,
    cover: 0.25,
  ),
);

class _Rows extends CustomPainter {
  const _Rows(this.shift);

  final double shift;

  static const _colors = [
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF212121),
    Color(0xFFF5F5F5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF))
      ..translate(0, shift);
    for (var row = 0; row * 22.0 < size.height + 22; row++) {
      canvas.drawRect(
        Rect.fromLTWH(0, row * 22.0 - 5, size.width, 22),
        Paint()..color = _colors[row % _colors.length],
      );
    }
  }

  @override
  bool shouldRepaint(_Rows old) => old.shift != shift;
}

// Rows and a band under the scale about the screen's corner, or, [onScreen],
// the band the scale widens laid outside it over where the scaled one lies;
// with [glass] over the band, outside the scale.
Widget _scene(double shift, {required bool onScreen, required bool glass}) {
  final band = HostedBand(
    _band(onScreen ? _scale : 1),
    paintsOverAt: _dpr,
  );
  return RepaintBoundary(
    key: _key,
    child: Stack(
      textDirection: TextDirection.ltr,
      children: [
        Positioned.fill(
          child: Transform.scale(
            scale: _scale,
            alignment: Alignment.topLeft,
            child: Stack(
              textDirection: TextDirection.ltr,
              children: [
                Positioned.fill(child: CustomPaint(painter: _Rows(shift))),
                if (!onScreen)
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    height: _bandHeight,
                    child: band,
                  ),
              ],
            ),
          ),
        ),
        if (onScreen)
          Positioned(
            left: 0,
            top: 0,
            width: _view.width * _scale,
            height: _bandHeight * _scale,
            child: band,
          ),
        if (glass)
          Positioned.fromRect(
            rect: _button,
            child: const LiquidGlassLayer(
              child: LiquidGlass(
                shape: LiquidRoundedSuperellipse(radius: 26),
                child: SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  );
}

LiquidGlassBackdropFilterLayer _bandLayer(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().single;

void main() {
  for (final glass in [false, true]) {
    testWidgets(
      'a band on a scaled sheet${glass ? ', under glass,' : ''} is drawn from '
      'a copy as the band the scale widens, where the scale lays it on the '
      'screen',
      (tester) async {
        final copies = debugLiquidGlassReadsCopies;
        addTearDown(() => debugLiquidGlassReadsCopies = copies);
        debugLiquidGlassReadsCopies = true;
        useView(tester, _view * _dpr, pixelRatio: _dpr);
        await tester.runAsync(precacheLiquidGlass);
        LiquidGlassFrameReport? report;
        void hear(LiquidGlassFrameReport heard) => report = heard;
        LiquidGlassFrameReports.addListener(hear);
        addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
        Future<(List<int>, LiquidGlassFrameReport)> capture({
          required bool onScreen,
        }) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(_scene(0, onScreen: onScreen, glass: glass));
          await tester.pumpWidget(
            _scene(-10, onScreen: onScreen, glass: glass),
          );
          expect(_bandLayer(tester).serves, isTrue, reason: '$onScreen');
          return (
            await boundaryPixels(tester, find.byKey(_key), pixelRatio: _dpr),
            report!,
          );
        }

        final (scaled, scaledReport) = await capture(onScreen: false);
        final (onScreen, onScreenReport) = await capture(onScreen: true);
        final most = largestDifference(onScreen, scaled);
        debugPrint(
          'scaled band${glass ? ' under glass' : ''}: copy against the band '
          'on the screen, most $most levels',
        );
        expect(most, lessThanOrEqualTo(2));
        expect(
          scaledReport.reads,
          hasLength(glass ? 1 : onScreenReport.reads.length),
          reason: 'glass over the band draws it in its own filter',
        );
        expect(scaledReport.passes, onScreenReport.passes);
      },
      skip: skipProperGlassTests,
    );
  }
}
