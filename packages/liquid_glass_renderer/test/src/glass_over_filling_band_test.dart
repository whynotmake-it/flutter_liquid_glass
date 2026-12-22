// Run with `flutter test --enable-impeller --enable-flutter-gpu`: the band
// and the glass over it read copies, which only Impeller draws.
//
// A navigation bar's button over a scroll edge that fills its pocket: glass
// of a control's size blurs nothing and fills of its own, so it shares the
// band's read and draws the band under itself, where it would otherwise read
// a copy of its own that holds the band drawn again.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';

import 'hosted_band.dart';
import 'shared.dart';

const _dpr = 2.625;
const _view = Size(200, 160);
const _bandHeight = 79.0;
const _button = Rect.fromLTWH(140, 20, 52, 52);
const _key = ValueKey('page');

// The hard band of a scroll edge under a light bar, as apple_liquid_glass
// draws it: radius 2, its pocket fill, the background faded halfway over
// the content, the hairline at its inner side.
const _band = LiquidGlassFrostBand.hard(
  sigma: 3.835,
  edge: AxisDirection.up,
  fadeColor: Color(0x80FFFFFF),
  lineColor: Color(0x1A000000),
  saturation: 1.25,
  lighten: 0.03,
  frostStart: 15 / _bandHeight,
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

enum _Page { text, solid }

class _Content extends CustomPainter {
  const _Content(this.page, this.shift);

  final _Page page;

  // How far down the rows lie.
  final double shift;

  static const _rows = [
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
    switch (page) {
      case _Page.solid:
        for (var row = 0; row * 22.0 < size.height; row++) {
          canvas.drawRect(
            Rect.fromLTWH(0, row * 22.0 - 5, size.width, 22),
            Paint()..color = _rows[row % _rows.length],
          );
        }
      case _Page.text:
        final ink = Paint()..color = const Color(0xFF1C1C1E);
        for (var row = 0; row * 20.0 < size.height; row++) {
          var x = 6.0 + (row * 5) % 11;
          var word = row;
          while (x < size.width - 4) {
            final letters = 2 + (word * 7) % 6;
            for (var i = 0; i < letters && x < size.width - 4; i++) {
              final tall = (word + i) % 3 == 0;
              canvas.drawRect(
                Rect.fromLTWH(x, row * 20.0 + (tall ? 4 : 7), 5, tall ? 11 : 8),
                ink,
              );
              x += 7;
            }
            x += 5;
            word++;
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Content old) => old.page != page || old.shift != shift;
}

Widget _scene(
  _Page page,
  Rect button,
  double shift,
  double dpr,
  double scale,
) => RepaintBoundary(
  key: _key,
  child: CustomPaint(
    painter: _Content(page, shift),
    child: Transform.scale(
      scale: scale,
      alignment: Alignment.topLeft,
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          Positioned.fill(child: CustomPaint(painter: _Content(page, shift))),
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            height: _bandHeight,
            child: HostedBand(_band, paintsOverAt: dpr),
          ),
          Positioned.fromRect(
            rect: button,
            child: const LiquidGlassLayer(
              child: LiquidGlass(
                shape: LiquidRoundedSuperellipse(radius: 26),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);

// The pixels a scene comes to show, the report of its last frame, and the
// most passes a frame of it took: on a device the last may draw held images.
typedef _Drawn = ({
  Uint8List bytes,
  int width,
  LiquidGlassFrameReport report,
  int passes,
});

Future<_Drawn> _drawn(
  WidgetTester tester,
  _Page page, {
  Rect button = _button,
  bool nested = false,
  double dpr = _dpr,
  double shift = 0,
  double scale = 1,
  Rect? movedTo,
}) async {
  useView(tester, _view * dpr, pixelRatio: dpr);
  debugLiquidGlassReadsCopies = true;
  debugGlassPolicy = nested
      ? const PlanPolicy(maxShapes: 0)
      : const PlanPolicy();
  addTearDown(() => debugGlassPolicy = const PlanPolicy());
  LiquidGlassFrameReport? report;
  var passes = 0;
  void hear(LiquidGlassFrameReport heard) {
    report = heard;
    passes = max(passes, heard.passes);
  }

  LiquidGlassFrameReports.addListener(hear);
  addTearDown(() => LiquidGlassFrameReports.removeListener(hear));
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(_scene(page, button, shift, dpr, scale));
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  if (movedTo != null) {
    await tester.pumpWidget(_scene(page, movedTo, shift, dpr, scale));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }
  final image = await boundaryImage(tester, find.byKey(_key), pixelRatio: dpr);
  return (
    bytes: image.bytes,
    width: image.width,
    report: report!,
    passes: passes,
  );
}

// How far the draw [a] lies from [b], each [width] pixels a row: the most
// any channel moves, and the most the channels of a box of 8 x 8 pixels
// move on average.
({int most, double broad}) _apart(Uint8List a, Uint8List b, int width) {
  final height = a.length ~/ (4 * width);
  var most = 0;
  for (var i = 0; i < a.length; i++) {
    final d = (a[i] - b[i]).abs();
    if (d > most) most = d;
  }
  var broad = 0.0;
  for (var y = 0; y + 8 <= height; y += 2) {
    for (var x = 0; x + 8 <= width; x += 2) {
      var sum = 0;
      for (var dy = 0; dy < 8; dy++) {
        for (var dx = 0; dx < 8; dx++) {
          final i = ((y + dy) * width + x + dx) * 4;
          for (var c = 0; c < 3; c++) {
            sum += (a[i + c] - b[i + c]).abs();
          }
        }
      }
      broad = max(broad, sum / (64 * 3));
    }
  }
  return (most: most, broad: broad);
}

// The fill cells the levels of [plan]'s copies in the frame draw, of
// those that carry any, where they draw fewer than all.
List<String> _fewerFillCells(GlassPlan plan) => [
  for (final read in plan.reads)
    if (read.source is SceneRead)
      if (CornerPlace.inFrame(read.layout) case final place
          when place.levels != null)
        if (place.fillDrawsFor(
              fillReads: read.fillReads,
              bandFillReads: read.bandFillReads,
            )
            case final draws when draws != allFillCells)
          '$draws',
];

void main() {
  // Exact: the levels draw only the fill cells the band and the glass read,
  // the others pass the copy on, so the frame is the one every cell draws.
  // Glass past the band's bottom reads a copy of its own, as nested glass
  // does, and the band's read alone draws all its fill cells.
  for (final (name, button, nested, fewer) in [
    ('inside the band', _button, false, true),
    ('at its left edge', _button.translate(-140, 0), false, true),
    ('at its right edge', _button.translate(8, 0), false, true),
    ('past its bottom', _button.translate(0, 20), false, false),
    ('nested', _button, true, false),
  ]) {
    for (final page in _Page.values) {
      testWidgets(
        'a filling band with glass $name over ${page.name} rows draws as '
        'with every fill cell drawn',
        (tester) async {
          final drawsFewer = <String>[];
          GlassComposer.debugOnPlan = (_, plan) =>
              drawsFewer.addAll(_fewerFillCells(plan));
          addTearDown(() => GlassComposer.debugOnPlan = null);
          final drawn = await _drawn(
            tester,
            page,
            button: button,
            nested: nested,
          );
          expect(drawsFewer.isNotEmpty, fewer, reason: '$drawsFewer');
          CopyLevelPasses.debugDrawsAllFillCells = true;
          addTearDown(() => CopyLevelPasses.debugDrawsAllFillCells = false);
          final all = await _drawn(
            tester,
            page,
            button: button,
            nested: nested,
          );
          expect(drawn.width, all.width);
          final apart = _apart(drawn.bytes, all.bytes, drawn.width);
          expect(apart.most, 0, reason: '$apart, ${drawsFewer.toSet()}');
        },
        skip: !ui.ImageFilter.isShaderFilterSupported,
        tags: 'composer',
      );
    }
  }

  // NEAR: the band's fill level is read as rows (LevelStrip.bandFillRows),
  // held in the layer's 8 bits a channel; the band and the glass lie at most
  // 1 level from the fill read whole, and 2 in a copy that halves them, which
  // rounds once more.
  for (final (name, button, nested) in [
    ('inside the band', _button, false),
    ('at its left edge', _button.translate(-140, 0), false),
    ('past its bottom', _button.translate(0, 20), false),
    ('nested', _button, true),
  ]) {
    for (final page in _Page.values) {
      testWidgets(
        'a filling band with glass $name over ${page.name} rows draws near '
        'its fill read whole',
        (tester) async {
          final rows = <int>[];
          GlassComposer.debugOnPlan = (_, plan) => rows.addAll([
            for (final read in plan.reads)
              if (read.source is SceneRead)
                if (CornerPlace.inFrame(read.layout).levels case final strip?
                    when strip.bandFillRows)
                  strip.passes,
          ]);
          addTearDown(() => GlassComposer.debugOnPlan = null);
          final drawn = await _drawn(
            tester,
            page,
            button: button,
            nested: nested,
          );
          expect(rows, isNotEmpty);
          CopyLevelPasses.debugReadsFillsWhole = true;
          addTearDown(() => CopyLevelPasses.debugReadsFillsWhole = false);
          final whole = await _drawn(
            tester,
            page,
            button: button,
            nested: nested,
          );
          final apart = _apart(drawn.bytes, whole.bytes, drawn.width);
          expect(
            apart.most,
            lessThanOrEqualTo(nested ? 2 : 1),
            reason: '$apart',
          );
        },
        skip: !ui.ImageFilter.isShaderFilterSupported,
        tags: 'composer',
      );
    }
  }

  testWidgets(
    'glass moving inside a filling band draws as with every fill cell drawn',
    (tester) async {
      final drawsFewer = <String>{};
      GlassComposer.debugOnPlan = (_, plan) =>
          drawsFewer.addAll(_fewerFillCells(plan));
      addTearDown(() => GlassComposer.debugOnPlan = null);
      final moved = _button.translate(-100, 0);
      final drawn = await _drawn(tester, _Page.text, movedTo: moved);
      expect(drawsFewer, hasLength(greaterThan(1)), reason: '$drawsFewer');
      CopyLevelPasses.debugDrawsAllFillCells = true;
      addTearDown(() => CopyLevelPasses.debugDrawsAllFillCells = false);
      final all = await _drawn(tester, _Page.text, movedTo: moved);
      final apart = _apart(drawn.bytes, all.bytes, drawn.width);
      expect(apart.most, 0, reason: '$apart, $drawsFewer');
    },
    skip: !ui.ImageFilter.isShaderFilterSupported,
    tags: 'composer',
  );

  testWidgets(
    'glass that fills of its own inside a filling band shares its read',
    (tester) async {
      final joined = await _drawn(tester, _Page.text);
      expect(joined.report.reads, hasLength(1));
      expect(
        joined.report.passes,
        4,
        reason: 'the copy, its levels and the rows of its band fill',
      );
      final nested = await _drawn(tester, _Page.text, nested: true);
      expect(nested.report.reads, hasLength(2));
      expect(
        nested.report.passes,
        11,
        reason:
            'glass of its own read draws the band again inside its copy, '
            "the band's fill read as rows",
      );
    },
    skip: !ui.ImageFilter.isShaderFilterSupported,
    tags: 'composer',
  );

  runScaledBandTests();

  testWidgets(
    'glass that fills of its own partly outside a filling band reads apart',
    (tester) async {
      final drawn = await _drawn(
        tester,
        _Page.text,
        button: _button.translate(0, 20),
      );
      expect(drawn.report.reads, hasLength(2));
      expect(drawn.report.notes.single, endsWith('other look'));
    },
    skip: !ui.ImageFilter.isShaderFilterSupported,
    tags: 'composer',
  );

  // NEAR: the glass fills from the band drawn over its fill level, where its
  // own copy would hold the band and fill from that. Measured over the rows
  // at two ratios and four places, the dark solid row starting at the band's
  // bottom at -4: at most 18 levels at a pixel, 4.04 over the worst box of
  // 8 x 8 pixels.
  for (final page in _Page.values) {
    for (final dpr in [2.625, 3.0]) {
      for (final shift in [0.0, -4.0, 7.0, 13.0]) {
        testWidgets(
          'glass sharing the band read draws it under itself over '
          '${page.name} rows moved by $shift at $dpr as glass that reads it '
          'from a copy of its own does',
          (tester) async {
            final joined = await _drawn(tester, page, dpr: dpr, shift: shift);
            final nested = await _drawn(
              tester,
              page,
              nested: true,
              dpr: dpr,
              shift: shift,
            );
            final apart = _apart(joined.bytes, nested.bytes, joined.width);
            expect(apart.most, lessThanOrEqualTo(22), reason: '$apart');
            expect(apart.broad, lessThanOrEqualTo(5), reason: '$apart');
          },
          skip: !ui.ImageFilter.isShaderFilterSupported,
          tags: 'composer',
        );
      }
    }
  }
}

/// Shared host/device workload: scaled glass that draws the band it joins.
void runScaledBandTests() {
  // A sheet at its middle detent stands a few percent smaller than its
  // layout, its navigation bar with it.
  for (final scale in [0.964, 1.02]) {
    for (final page in _Page.values) {
      testWidgets(
        'scaled by $scale, glass inside a filling band shares its read over '
        '${page.name} rows',
        (tester) async {
          final joined = await _drawn(tester, page, scale: scale);
          expect(joined.report.reads, hasLength(1));
          final nested = await _drawn(tester, page, scale: scale, nested: true);
          expect(nested.report.reads, hasLength(2));
          expect(joined.passes, lessThan(nested.passes));
          final apart = _apart(joined.bytes, nested.bytes, joined.width);
          debugPrint('scaled by $scale over ${page.name}: $apart');
          expect(apart.most, lessThanOrEqualTo(22), reason: '$apart');
          expect(apart.broad, lessThanOrEqualTo(5), reason: '$apart');
        },
        skip: !ui.ImageFilter.isShaderFilterSupported,
        tags: 'composer',
      );
    }
  }
}
