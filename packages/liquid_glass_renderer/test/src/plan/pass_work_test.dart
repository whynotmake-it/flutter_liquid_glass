import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';

LevelStrip _strip(CopyLevels levels) => LevelStrip(
  levels,
  devicePixelRatio: 1,
  share: 1,
  copy: const Size(300, 60),
  grid: Offset.zero,
);

void main() {
  test('a strip that only feeds its fill reads its level 2 with a tent of '
      'one stride, and its fill cells with one of two', () {
    final strip = _strip(const CopyLevels(fill: 15.5));
    expect((strip.first, strip.last, strip.fillStride), (2, 2, 16));
    expect(
      levelPassesWork(strip, strip.size, fills: allFillCells, rows: true),
      const LiquidGlassPassWork(
        passes: 2,
        pixels: 2 * 300 * 79,
        reads:
            (300 * 79 - 78 * 18 + 78 * 18 * 4 * 4) +
            (300 * 79 - 22 * 7 + 22 * 7 * 8 * 8),
      ),
      reason:
          'a 300 x 79 layer; level 2 holds 76 x 16 cells and a ring, each '
          'reading 4 x 4 pairs; the fill 20 x 5 cells and a ring, each 8 x 8',
    );
  });

  test('a strip whose glass reads its levels reads them with a tent of two '
      'strides', () {
    final strip = _strip(const CopyLevels(least: 1.2, most: 1.2));
    expect((strip.first, strip.last, strip.passes), (1, 2, 1));
    expect(
      levelPassesWork(strip, strip.size, fills: allFillCells, rows: true),
      const LiquidGlassPassWork(
        passes: 1,
        pixels: 300 * 94,
        reads:
            300 * 94 -
            (153 * 33 + 78 * 18) +
            153 * 33 * 4 * 4 +
            78 * 18 * 8 * 8,
      ),
      reason:
          'level 1 holds 150 x 30 cells and a ring, each reading 4 x 4 '
          'pairs; level 2 8 x 8',
    );
  });

  test('a fill read as rows reads one pair a cell down its column, after a '
      'pass that reads the rows across', () {
    final strip = _strip(const CopyLevels(fill: 60));
    expect(strip.fillRows, isTrue);
    final rows = levelPassesWork(
      strip,
      strip.size,
      fills: allFillCells,
      rows: true,
    );
    final whole = levelPassesWork(
      strip,
      strip.size,
      fills: allFillCells,
      rows: false,
    );
    expect(rows.passes, 3);
    expect(rows.reads, lessThan(whole.reads));
  });
}
