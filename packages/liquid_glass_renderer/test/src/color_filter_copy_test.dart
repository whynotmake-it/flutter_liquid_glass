@Tags(['composer'])
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/filter_plan_site.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

// Mixes each channel from the others and shifts it, so that a pixel filtered
// twice, in part or not at all reads apart from one filtered once.
const _matrix = <double>[
  0.5, 0.3, 0.2, 0, 20, //
  0.1, 0.6, 0.2, 0, -10, //
  0.3, 0.3, 0.3, 0, 5, //
  0, 0, 0, 1, 0, //
];

const _rows = 40;
const _rowHeight = 13.7;
const _filteredRows = [9, 10];
const _left = 30.3;
const _right = 20.7;
const _view = Size(200, 160);

Color _block(int row, int column) => Color.fromARGB(
  255,
  (row * 37 + column * 101) % 256,
  (row * 91 + column * 59) % 256,
  (row * 53 + column * 17) % 256,
);

Widget _filter({required bool enabled}) => LiquidGlassBackdropFilter(
  enabled: enabled,
  effect: const LiquidGlassFilterEffect.image(
    ui.ColorFilter.matrix(_matrix),
    reach: 0,
  ),
  child: const SizedBox.expand(),
);

// How the color filters lie over the blocks.
enum _Lay {
  // One filter stands over a list of the blocks.
  standing,
  // Two rows of a list of the blocks that tile have a filter each.
  onRows,
  // Two rows that tile of a list with nothing else in it have a filter
  // each, over blocks that hold still.
  overStill,
}

// Rows of three colored blocks, painted in one picture.
Widget _blocks(int rows) => Column(
  children: [
    for (var row = 0; row < rows; row++)
      SizedBox(
        height: _rowHeight,
        child: Row(
          children: [
            for (var column = 0; column < 3; column++)
              Expanded(
                child: ColoredBox(
                  color: _block(row, column),
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
  ],
);

Widget _list(
  ScrollController controller, {
  required bool filters,
  _Lay lay = _Lay.onRows,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      if (lay == _Lay.overStill)
        Positioned(
          left: 0,
          top: 0,
          right: 0,
          height: _rows * _rowHeight,
          child: _blocks(_rows),
        ),
      ListView(
        controller: controller,
        children: [
          SizedBox(
            height: _rows * _rowHeight,
            child: Stack(
              children: [
                if (lay != _Lay.overStill) _blocks(_rows),
                if (lay != _Lay.standing)
                  for (final row in _filteredRows)
                    Positioned(
                      left: _left,
                      right: _right,
                      top: row * _rowHeight,
                      height: _rowHeight,
                      child: _filter(enabled: filters),
                    ),
              ],
            ),
          ),
        ],
      ),
      if (lay == _Lay.standing)
        Positioned(
          left: _left,
          right: _right,
          top: 40.4,
          height: 30.6,
          child: _filter(enabled: filters),
        ),
    ],
  ),
);

// A card that scrolls, its corners cut by a clip that moves with it and
// filled by a color filter before its rows, over blocks that hold still: the
// card of a list section drawn as one sliver.
Widget _card(ScrollController controller) => Directionality(
  textDirection: TextDirection.ltr,
  child: Stack(
    fit: StackFit.expand,
    children: [
      Positioned(
        left: 0,
        top: 0,
        right: 0,
        height: _rows * _rowHeight,
        child: _blocks(_rows),
      ),
      CustomScrollView(
        controller: controller,
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                child: SizedBox(
                  height: 400,
                  child: Stack(
                    children: [
                      Positioned.fill(child: _filter(enabled: true)),
                      for (var row = 0; row < 20; row++)
                        Positioned(
                          left: 40,
                          top: row * 20.0 + 4,
                          width: 30,
                          height: 10,
                          child: const ColoredBox(color: Color(0xFF202020)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 600)),
        ],
      ),
    ],
  ),
);

List<LiquidGlassBackdropFilterLayer> _layers(WidgetTester tester) =>
    tester.layers.whereType<LiquidGlassBackdropFilterLayer>().toList();

// [plain] seen through the matrix, channel by channel.
int _through(Uint8List plain, int at, int channel) => throughColorMatrix(
  _matrix,
  plain.buffer.asUint8List(plain.offsetInBytes + at, 4),
)[channel].round().clamp(0, 255);

void main() {
  final binding = SubmittedSceneBinding();

  setUp(() => debugLiquidGlassReadsCopies = true);

  Future<List<LiquidGlassFrameReport>> scroll(
    WidgetTester tester, {
    required _Lay lay,
    required double step,
  }) async {
    useView(tester, _view * 3, pixelRatio: 3);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller, filters: true, lay: lay));
    final reports = <LiquidGlassFrameReport>[];
    LiquidGlassFrameReports.addListener(reports.add);
    addTearDown(() => LiquidGlassFrameReports.removeListener(reports.add));
    final frames = math.min(20, 140 ~/ step);
    for (var frame = 1; frame <= frames; frame++) {
      controller.jumpTo(frame * step);
      await tester.pump();
      for (final layer in _layers(tester)) {
        expect(layer.serves, isTrue);
      }
    }
    return reports;
  }

  for (final step in [0.7, 12.0]) {
    for (final lay in [_Lay.standing, _Lay.onRows]) {
      final where = lay == _Lay.standing
          ? 'over a list that scrolls under it'
          : 'on a list that scrolls with what lies under it';
      testWidgets(
        'a color filter $where by $step points a frame is drawn from a copy '
        'in the frame, and no frame draws an image of it',
        (tester) async {
          final reports = await scroll(tester, lay: lay, step: step);
          expect(
            reports.map(
              (report) => report.picturesRecorded + report.imagesDrawn,
            ),
            everyElement(0),
          );
        },
        skip: skipProperGlassTests,
      );
    }

    // What lies under it holds still, so the plan buys an image of it, with
    // room around it, as it does for glass, and buys another where the
    // filter leaves the room.
    testWidgets(
      'a color filter that scrolls by $step points a frame over what holds '
      'still never draws an image two frames running',
      (tester) async {
        final reports = await scroll(tester, lay: _Lay.overStill, step: step);
        final drawn = [for (final report in reports) report.imagesDrawn > 0];
        for (var frame = 1; frame < drawn.length; frame++) {
          expect(
            drawn[frame] && drawn[frame - 1],
            isFalse,
            reason: 'frames ${frame - 1} and $frame',
          );
        }
      },
      skip: skipProperGlassTests,
    );
  }

  // Under a scale, Impeller's own read of the backdrop draws it again
  // through the scale and is up to 32 levels off at the blocks' edges here,
  // where a copy draws the screen's own pixels.
  // Impeller drops an opacity handed down to the filter a scene read draws
  // through, so a read that fades comes from an image or the backdrop, and
  // the backdrop gives a color filter the pixels a copy would.
  testWidgets(
    'a color filter that fades over what moves under it reads the backdrop '
    'rather than an image bought every frame',
    (tester) async {
      useView(tester, _view * 3, pixelRatio: 3);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final sources = <LiquidGlassReadSource>[];
      void listen(LiquidGlassFrameReport report) =>
          sources.addAll(report.reads.map((read) => read.source));
      LiquidGlassFrameReports.addListener(listen);
      addTearDown(() => LiquidGlassFrameReports.removeListener(listen));
      await tester.pumpWidget(Opacity(opacity: 0.6, child: _card(controller)));
      for (var frame = 1; frame <= 10; frame++) {
        controller.jumpTo(frame * 2.0);
        await tester.pump();
      }
      expect(sources, isNotEmpty);
      expect(sources, everyElement(LiquidGlassReadSource.backdrop));
    },
    skip: skipProperGlassTests,
  );

  for (final (dpr, scale) in [(2.625, 1.0), (3.0, 1.0), (2.625, 0.964)]) {
    for (final fromImage in [false, true]) {
      testWidgets(
        'at $dpr device pixels a point'
        '${scale == 1 ? '' : ', scaled by $scale'}, '
        'two color filters that tile are drawn from '
        '${fromImage ? 'images' : 'a copy in the frame'} as the matrix over '
        'what lies under them, each pixel once',
        (tester) async {
          useView(tester, _view * dpr, pixelRatio: dpr);
          binding
            ..captureWidth = (_view.width * dpr).round()
            ..captureHeight = (_view.height * dpr).round();
          final controller = ScrollController();
          addTearDown(controller.dispose);
          Widget list({required bool filters}) => scale == 1
              ? _list(controller, filters: filters)
              : Transform.scale(
                  scale: scale,
                  child: _list(controller, filters: filters),
                );
          // Where a point of the list lies on the screen.
          double onScreen(double at, double length) =>
              length / 2 + (at - length / 2) * scale;
          await tester.pumpWidget(list(filters: false));
          controller.jumpTo(3.3);
          await tester.pump();
          final plain = await binding.nextFrameBytes(tester);

          await tester.pumpWidget(list(filters: true));
          controller.jumpTo(3.4);
          await tester.pump();
          controller.jumpTo(3.3);
          await tester.pump();
          if (fromImage) {
            for (var frame = 0; frame < 120; frame++) {
              if (_layers(tester).every((l) => l.debugImageCopy != null)) {
                break;
              }
              tester.binding.scheduleFrame();
              await tester.pump();
            }
          }
          final copied = await binding.nextFrameBytes(tester);
          for (final layer in _layers(tester)) {
            expect(layer.serves, isTrue);
            expect(
              layer.debugImageCopy != null,
              fromImage,
              reason: fromImage ? 'drawn from an image' : 'drawn in the frame',
            );
          }

          final width = binding.captureWidth;
          final top = onScreen(
            _filteredRows.first * _rowHeight - 3.3,
            _view.height,
          );
          final bottom = onScreen(
            (_filteredRows.last + 1) * _rowHeight - 3.3,
            _view.height,
          );
          final left = onScreen(_left, _view.width);
          final right = onScreen(_view.width - _right, _view.width);
          var seams = 0;
          for (var y = 0; y < binding.captureHeight; y++) {
            for (var x = 0; x < width; x++) {
              final at = (y * width + x) * 4;
              final px = (x + 0.5) / dpr;
              final py = (y + 0.5) / dpr;
              final reach = 1 / dpr;
              final inside =
                  px > left + reach &&
                  px < right - reach &&
                  py > top + reach &&
                  py < bottom - reach;
              final outside =
                  px < left - reach ||
                  px > right + reach ||
                  py < top - reach ||
                  py > bottom + reach;
              bool near(int Function(int channel) want) => [
                for (var c = 0; c < 3; c++) (copied[at + c] - want(c)).abs(),
              ].every((apart) => apart <= 1);
              final filtered = near((c) => _through(plain, at, c));
              final asItWas = near((c) => plain[at + c]);
              if (inside) {
                expect(filtered, isTrue, reason: 'filtered at ($x, $y)');
              } else if (outside) {
                expect(asItWas, isTrue, reason: 'left alone at ($x, $y)');
              } else if (!filtered && !asItWas) {
                seams++;
              }
            }
          }
          expect(seams, 0, reason: 'pixels filtered in part or twice');
        },
        skip: skipProperGlassTests,
      );
    }
  }

  // The clip is laid again every frame where the card now lies, which
  // changes what is drawn inside it and nothing under the filter.
  testWidgets(
    'a color filter that fills a card whose clip scrolls with it, over what '
    'holds still, comes to draw from an image it holds',
    (tester) async {
      useView(tester, _view * 3, pixelRatio: 3);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_card(controller));
      var fromImage = 0;
      for (var frame = 1; frame <= 30; frame++) {
        controller.jumpTo(frame * 2.0);
        await tester.pump();
        if (_layers(tester).single.debugImageCopy != null) fromImage++;
      }
      expect(fromImage, greaterThan(20));
    },
    skip: skipProperGlassTests,
  );
}
