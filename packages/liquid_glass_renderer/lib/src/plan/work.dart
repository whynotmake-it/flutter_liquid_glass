import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';

/// One pass over [size] that reads [reads] texels a pixel, or none counted.
@internal
LiquidGlassPassWork passOver(Size size, {int reads = 0}) {
  final pixels = _pixels(size);
  return LiquidGlassPassWork(passes: 1, pixels: pixels, reads: pixels * reads);
}

int _pixels(Size size) => size.width.ceil() * size.height.ceil();

/// What a backdrop filter over [size] draws every frame: Impeller's blur of
/// what it reads where it [blurs], and the filter's own pass.
@internal
Map<LiquidGlassPassKind, LiquidGlassPassWork> backdropFilterWork(
  Size size, {
  required bool blurs,
}) => {
  if (blurs) LiquidGlassPassKind.blur: impellerBlurOver(size),
  LiquidGlassPassKind.glass: passOver(size),
};

/// Whether Impeller blurs what [filter] reads: a frost, or an image filter
/// that reaches past its clip and changes no colour, as a blur does.
@internal
bool blursBackdrop(ResolvedBackdropFilter filter) =>
    filter.frost != null || (filter.color == null && filter.reach > 0);

/// Impeller's blur of [size]: its passes, each counted over all of it.
@internal
LiquidGlassPassWork impellerBlurOver(Size size) => LiquidGlassPassWork(
  passes: ImpellerBlur.passes,
  pixels: ImpellerBlur.passes * _pixels(size),
);

/// The passes that draw [strip]'s levels in a layer of [layer] pixels,
/// drawing the fill cells [fills], as copy_levels_pass.glsl reads them: a
/// pixel that writes no cell reads one texel, a cell of a level its tent's
/// pairs, a pair of texels read between them once. A fill level the strip
/// reads as rows (`LevelStrip.fillRows`) is read so where [rows], else
/// whole.
@internal
LiquidGlassPassWork levelPassesWork(
  LevelStrip strip,
  Size layer, {
  required FillDraws fills,
  required bool rows,
}) {
  final area = _pixels(layer);
  LiquidGlassPassWork pass(int written, int tent) => LiquidGlassPassWork(
    passes: 1,
    pixels: area,
    reads: max(area - written, 0) + tent,
  );

  var written = 0;
  var tent = 0;
  void level(int k, {required int sourceLevel}) {
    final cells = strip.cellsOf(k);
    final count =
        (cells.width.toInt() + 2 * levelRing) *
        (cells.height.toInt() + 2 * levelRing);
    final side = strip.reach * (1 << k) ~/ (1 << sourceLevel);
    written += count;
    tent += count * side * side;
  }

  for (var k = strip.first; k <= min(strip.last, coarseSourceLevel); k++) {
    level(k, sourceLevel: 0);
  }
  var work = pass(written, tent);
  if (strip.passes == 1) return work;

  written = 0;
  tent = 0;
  for (var k = coarseSourceLevel + 1; k <= strip.last; k++) {
    level(k, sourceLevel: coarseSourceLevel);
  }
  var rowWritten = 0;
  var rowTent = 0;
  void fill(int stride, FillCells? drawn, {required bool band}) {
    if (stride <= 0) return;
    final (across, down) = strip.fillCellsOf(band: band);
    final cells =
        drawn ??
        (
          left: -levelRing,
          top: -levelRing,
          right: across - 1 + levelRing,
          bottom: down - 1 + levelRing,
        );
    final columns = cells.right - cells.left + 1;
    final cellRows = cells.bottom - cells.top + 1;
    final side = levelReach * stride ~/ (1 << coarseSourceLevel);
    final readsRows = rows && (band ? strip.bandFillRows : strip.fillRows);
    written += columns * cellRows;
    if (!readsRows) {
      tent += columns * cellRows * side * side;
      return;
    }
    tent += columns * cellRows * side;
    final sourceRows =
        strip.cellsOf(coarseSourceLevel).height.toInt() + 2 * levelRing;
    final reach = cellRows * stride ~/ (1 << coarseSourceLevel) + 2 * side + 2;
    final rowsDrawn = min(reach, sourceRows);
    rowWritten += columns * rowsDrawn;
    rowTent += columns * rowsDrawn * side;
  }

  fill(strip.fillStride, fills.fill, band: false);
  fill(strip.bandFillStride, fills.bandFill, band: true);
  work += pass(written, tent);
  if (strip.passes == 3) work += pass(rowWritten, rowTent);
  return work;
}
