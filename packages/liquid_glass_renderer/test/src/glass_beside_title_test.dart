// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the band
// and the glass over it read copies, which only Impeller draws.
//
// A bar's title lies between its buttons, painted over the scroll edge and
// under the glass of the buttons, which is one layer: the glass covers the
// title's row and not the title.
@Tags(['composer'])
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'hosted_band.dart';
import 'shared.dart';

const _dpr = 3.0;
const _view = Size(360, 160);
const _key = ValueKey('page');
const _back = Rect.fromLTWH(12, 20, 44, 44);
const _more = Rect.fromLTWH(304, 20, 44, 44);

const _band = LiquidGlassFrostBand.hard(
  sigma: 3.835,
  edge: AxisDirection.up,
  fadeColor: Color(0x80FFFFFF),
  lineColor: Color(0x1A000000),
  saturation: 1.25,
  lighten: 0.03,
  frostStart: 15 / 79,
  frostFloor: 0.25,
  taper: LiquidGlassFrostTaper(
    atZero: 0,
    atQuarter: 0.2714,
    atHalf: 0.4631,
    atThreeQuarters: 0.7473,
  ),
  fill: LiquidGlassFrostFill(
    sigma: 30.2,
    lighten: 0.6,
    darken: 0.4,
    cover: 0.25,
  ),
);

class const _Rows() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    for (var row = 0; row * 40.0 < size.height; row++) {
      canvas.drawRect(
        Rect.fromLTWH(0, row * 40.0 + 90, size.width, 20),
        Paint()..color = const Color(0xFF1E88E5),
      );
    }
  }

  @override
  bool shouldRepaint(_Rows oldDelegate) => false;
}

// Bars of ink as tall as a title's letters.
class const _Letters() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 5, size.height),
        Paint()..color = const Color(0xFF000000),
      );
    }
  }

  @override
  bool shouldRepaint(_Letters oldDelegate) => false;
}

Widget _button(Rect rect) => Positioned.fromRect(
  rect: rect,
  child: const LiquidGlass(
    shape: LiquidRoundedSuperellipse(radius: 22),
    child: SizedBox.expand(),
  ),
);

Widget _scene(Rect? title, {double? blend}) {
  final buttons = Stack(children: [_button(_back), _button(_more)]);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: RepaintBoundary(
      key: _key,
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _Rows())),
          ),
          const Positioned(
            left: 0,
            top: 0,
            right: 0,
            height: 79,
            child: HostedBand(_band, paintsOverAt: _dpr),
          ),
          if (title != null)
            Positioned.fromRect(
              rect: title,
              child: const RepaintBoundary(
                child: CustomPaint(painter: _Letters()),
              ),
            ),
          Positioned.fill(
            child: LiquidGlassLayer(
              child: blend == null
                  ? buttons
                  : LiquidGlassBlendGroup(blend: blend, child: buttons),
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  late LiquidGlassFrameReport report;
  void hear(LiquidGlassFrameReport heard) => report = heard;
  setUp(() {
    debugLiquidGlassReadsCopies = true;
    LiquidGlassFrameReports.addListener(hear);
  });
  tearDown(() {
    LiquidGlassFrameReports.removeListener(hear);
    debugGlassPolicy = const PlanPolicy();
  });

  Future<Uint8List> drawn(
    WidgetTester tester,
    Rect? title, {
    double? blend,
    bool apart = false,
  }) async {
    useView(tester, _view * _dpr, pixelRatio: _dpr);
    debugGlassPolicy = apart
        ? const PlanPolicy(maxShapes: 0)
        : const PlanPolicy();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_scene(title, blend: blend));
    await tester.pump(const Duration(milliseconds: 16));
    final image = await boundaryImage(
      tester,
      find.byKey(_key),
      pixelRatio: _dpr,
    );
    return image.bytes;
  }

  // NEAR: the glass of the shared read does not show the title at its rims,
  // which a read of its own holds. Glass of a control's size draws what lies
  // inside it, so the two lie as far apart as with no title: 3 levels.
  for (final gap in [2.0, 8.0]) {
    testWidgets('buttons over a scroll edge share its read with a title $gap '
        'beside one of them', (tester) async {
      final title = Rect.fromLTWH(_back.right + gap, 32, 120, 20);
      final shared = await drawn(tester, title);
      expect(report.reads, hasLength(1));
      final apart = await drawn(tester, title, apart: true);
      expect(report.reads, hasLength(2));
      expect(largestDifference(shared, apart), lessThanOrEqualTo(3));
    }, skip: !ui.ImageFilter.isShaderFilterSupported);
  }

  testWidgets('a button over the title reads it', (tester) async {
    final title = Rect.fromLTWH(_back.right - 6, 32, 120, 20);
    await drawn(tester, title);
    expect(report.reads, hasLength(2));
    expect(report.notes, contains(endsWith('painted over after its lead')));
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('buttons lie over the title once near enough to fuse', (
    tester,
  ) async {
    final title = Rect.fromLTWH(_back.right + 64, 32, 120, 20);
    final between = _more.left - _back.right;
    final paintedOver = contains(endsWith('painted over after its lead'));
    await drawn(tester, title, blend: between - 1);
    expect(report.notes, isNot(paintedOver));
    await drawn(tester, title, blend: between + 1);
    expect(report.notes, paintedOver);
  }, skip: !ui.ImageFilter.isShaderFilterSupported);
}
