@Tags(['composer'])
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';

// A copy of noise in blocks of 3 x 3 pixels, the hardest edges a fill
// averages.
ui.Picture _noise(Size size) {
  final random = Random(11);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (var y = 0.0; y < size.height; y += 3) {
    for (var x = 0.0; x < size.width; x += 3) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, 3, 3),
        Paint()..color = Color(0xFF000000 | random.nextInt(0xFFFFFF)),
      );
    }
  }
  return recorder.endRecording();
}

Future<Uint8List> _drawn(LevelStrip strip, FillDraws fills) async {
  final passes = CopyLevelPasses.of(strip, Offset.zero, fills: fills)!;
  expect(passes.filters, hasLength(3));
  final size = strip.size;
  final builder = ui.SceneBuilder();
  passes.push(builder, Offset.zero, size);
  builder.addPicture(Offset.zero, _noise(strip.copy));
  passes.pop(builder);
  final scene = builder.build();
  final image = scene.toImageSync(size.width.ceil(), size.height.ceil());
  scene.dispose();
  final bytes = await image.toByteData();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

// The most any channel of [a] lies from [b] inside the fill levels' columns
// of [strip] and outside them, each [width] pixels a row.
({int fills, int elsewhere}) _apart(
  Uint8List a,
  Uint8List b,
  LevelStrip strip,
  int width,
) {
  final columns = strip.fillColumns + strip.bandFillColumns;
  var fills = 0;
  var elsewhere = 0;
  for (var i = 0; i < a.length; i++) {
    final pixel = i ~/ 4;
    final (x, y) = (pixel % width, pixel ~/ width);
    final d = (a[i] - b[i]).abs();
    if (x < columns && y >= strip.top) {
      fills = max(fills, d);
    } else {
      elsewhere = max(elsewhere, d);
    }
  }
  return (fills: fills, elsewhere: elsewhere);
}

// A strip's name, its levels, the band its levels average and the fill
// cells its passes draw.
typedef _Case = (String, CopyLevels, Rect?, FillDraws);

void main() {
  test('a fill level is read as rows from its pairs a cell', () {
    expect(LevelStrip.pairsOf(24), 144);
    expect(LevelStrip.pairsOf(44), 484);
    LevelStrip strip(double fill, double bandFill) => LevelStrip(
      CopyLevels(least: 1, most: 6, fill: fill, bandFill: bandFill),
      devicePixelRatio: 2.625,
      share: 2,
      copy: const Size(540, 98),
      grid: Offset.zero,
    );
    final glass = strip(15.5, 0);
    expect((glass.fillStride, glass.fillRows, glass.passes), (20, false, 2));
    final band = strip(15.5, 30.2);
    expect(
      (band.bandFillStride, band.bandFillRows, band.passes),
      (44, true, 3),
    );
    expect(band.sparedPasses, 2);
    expect(glass.sparedPasses, glass.passes);
    expect(
      LevelStrip.pairsOf(band.bandFillStride),
      greaterThanOrEqualTo(
        PlanPolicy.fillRowPairs,
      ),
    );
    expect(band.across, glass.across + band.bandFillColumns * 2);
  });

  // NEAR: the rows are held in the layer's 8 bits a channel. Over noise of
  // 3 x 3 pixel blocks, the hardest edges a fill averages, a fill cell read
  // as rows lies at most 1 level from the cell read whole, with and without
  // weighing pixels by the copy's band, every cell drawn or a window of
  // them; every other pixel is the same.
  testWidgets('fill levels read as rows lie within a level of those read '
      'whole', (tester) async {
    await tester.runAsync(precacheLiquidGlass);
    expect(CopyLevelPasses.ready, isTrue);
    addTearDown(() => CopyLevelPasses.debugReadsFillsWhole = false);
    const copy = Size(240, 150);
    const window = (left: 1, top: 0, right: 3, bottom: 2);
    for (final (name, levels, band, fills) in <_Case>[
      (
        'a glass fill',
        const CopyLevels(least: 1, most: 6, fill: 40),
        null,
        allFillCells,
      ),
      (
        'a glass fill in a window',
        const CopyLevels(least: 1, most: 6, fill: 40),
        null,
        (fill: window, bandFill: null),
      ),
      (
        'a band fill',
        const CopyLevels(fill: 12, bandFill: 40),
        const Rect.fromLTRB(0, 0, 240, 70),
        allFillCells,
      ),
      (
        'a band fill in a window',
        const CopyLevels(fill: 12, bandFill: 40),
        const Rect.fromLTRB(0, 0, 240, 70),
        (fill: null, bandFill: window),
      ),
      (
        'two fills, cut by the copy',
        const CopyLevels(
          least: 2,
          most: 3,
          fill: 44,
          bandFill: 50,
          margin: 0,
        ),
        null,
        allFillCells,
      ),
    ]) {
      final strip = LevelStrip(
        levels,
        devicePixelRatio: 1,
        share: 1,
        copy: copy,
        grid: const Offset(37, -213),
        band: band,
      );
      expect(strip.fillRows || strip.bandFillRows, isTrue, reason: name);
      CopyLevelPasses.debugReadsFillsWhole = false;
      final rows = await tester.runAsync(() => _drawn(strip, fills));
      CopyLevelPasses.debugReadsFillsWhole = true;
      final whole = await tester.runAsync(() => _drawn(strip, fills));
      final apart = _apart(rows!, whole!, strip, strip.size.width.ceil());
      expect(apart.fills, lessThanOrEqualTo(1), reason: '$name: $apart');
      expect(apart.elsewhere, 0, reason: '$name: $apart');
    }
  }, skip: !ui.ImageFilter.isShaderFilterSupported);
}
