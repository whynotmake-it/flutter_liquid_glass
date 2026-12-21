import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/composer/pinned_layer.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_filter.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';

/// How glass blurs a copy it reads by depth, and mixes the copy's fill into
/// what it shows.
///
/// The blur runs piecewise linearly through four stops from the middle of
/// each shape to past its edge, as `BlurRecipe` does. The fill moves every
/// channel to the fill by one amount where the fill is lighter and by another
/// where it is darker, then covers the result, as `BlurFillRecipe` does.
@internal
@immutable
final class GlassBlur {
  /// A blur of [sigmas] at its stops and a fill mixed in by [fillMix].
  const GlassBlur({
    required this.sigmas,
    required this.depths,
    required this.fillMix,
  });

  /// No blur and no fill.
  static const none = GlassBlur(
    sigmas: [0, 0, 0, 0],
    depths: [0, 0, 0],
    fillMix: [0, 0, 0],
  );

  /// The sigmas, in device pixels, at the ramp's four stops from the deepest.
  final List<double> sigmas;

  /// The depths, in the geometry's pixels, of the stops after the deepest,
  /// which lies at the middle of each shape.
  final List<double> depths;

  /// How far a channel moves to the fill where the fill is lighter and where
  /// it is darker, and how much of the result the fill covers.
  final List<double> fillMix;

  @override
  bool operator ==(Object other) =>
      other is GlassBlur &&
      listEquals(other.sigmas, sigmas) &&
      listEquals(other.depths, depths) &&
      listEquals(other.fillMix, fillMix);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(sigmas),
    Object.hashAll(depths),
    Object.hashAll(fillMix),
  );
}

/// The final shader's uCopy, by [CopyLane], for glass blurring by [blur] a
/// copy whose levels [strip] lays out from [at] of a texture of [texels] to
/// a pixel of the shader's size, each copy pixel [share] device pixels along
/// each side; with no [strip], a read of no levels. Where the levels blur,
/// every stop of [blur] takes the [frost], in device pixels, the copy leaves
/// to it ([blurAdding]). With [bandFill], the glass fills from the scroll
/// edge's fill level in place of its own.
@internal
List<double> copyLanes({
  required LevelStrip? strip,
  required GlassBlur blur,
  double frost = 0,
  Offset at = Offset.zero,
  double texels = 1,
  int share = 1,
  bool bandFill = false,
}) {
  if (strip == null) return noCopyLanes(share: share);
  final grid = strip.grid;
  final (:inverseStride, :offset) = bandFill
      ? _fillAt(strip, strip.bandFillStride, strip.bandFillCellsAt, at)
      : _fillAt(strip, strip.fillStride, strip.fillCellsAt, at);
  return laneBlock(CopyLane.values, {
    CopyLane.levelTexels: [texels],
    CopyLane.levelGrid: [grid.dx, grid.dy],
    CopyLane.levelCopyAt: [at.dx, at.dy],
    CopyLane.levelRow: [at.dy + strip.cellsTop],
    CopyLane.levelBlurAt: [at.dx + strip.left + strip.columnOf(strip.first)],
    CopyLane.levelWidth: [strip.width.toDouble()],
    CopyLane.levelShare: [share.toDouble()],
    CopyLane.levelFinest: [strip.first.toDouble()],
    CopyLane.levelCoarsest: [if (strip.blurs) strip.last.toDouble() else 0],
    CopyLane.blurSigmas: strip.blurs
        ? [for (final sigma in blur.sigmas) blurAdding(sigma, frost)]
        : GlassBlur.none.sigmas,
    CopyLane.blurDepths: blur.depths,
    CopyLane.fillInverseStride: [inverseStride],
    CopyLane.fillMix: inverseStride > 0 ? blur.fillMix : GlassBlur.none.fillMix,
    CopyLane.fillOffset: [offset.dx, offset.dy],
  });
}

/// Where a scroll edge reads its fill from the levels [strip] lays out from
/// [at] (see [copyLanes]): the inverse of the fill level's stride, 0 for
/// none, and where a copy pixel's fill cell lies, as `levelFill` takes them.
@internal
List<double> bandFillLanes(LevelStrip? strip, {Offset at = Offset.zero}) {
  if (strip == null) return const [0, 0, 0];
  final (:inverseStride, :offset) = _fillAt(
    strip,
    strip.bandFillStride,
    strip.bandFillCellsAt,
    at,
  );
  return [inverseStride, offset.dx, offset.dy];
}

// The inverse of [stride], 0 for none, and the offset `levelFill` adds to a
// copy uv scaled by it to reach the cell of a fill level of [stride] whose
// cells start at [cells], from [at] of the texture.
({double inverseStride, Offset offset}) _fillAt(
  LevelStrip strip,
  int stride,
  Offset cells,
  Offset at,
) {
  if (stride <= 0) return (inverseStride: 0, offset: Offset.zero);
  final grid = strip.grid;
  final fill = at + cells;
  return (
    inverseStride: 1 / stride,
    offset: Offset(
      fill.dx + (grid.dx - at.dx) / stride - (grid.dx / stride).floor(),
      fill.dy + (grid.dy - at.dy) / stride - (grid.dy / stride).floor(),
    ),
  );
}

/// The levels a copy carries beside it ([LevelStrip]), drawn by one to three
/// layers the copy is drawn in. The inner one averages the copy into the
/// levels up to [coarseSourceLevel]; the outer one averages that level into
/// the coarser levels and the fill level; one between writes the rows of the
/// fill levels read as rows ([LevelStrip.fillRows]), which only the outer
/// one of such a strip reads (copy_levels_fill_rows*.frag): the passes of
/// other strips pay nothing for them.
///
/// NEAR: a cell at the copy's edge weighs the edge's own pixels again for
/// what lies past it, but for the coarser levels and the fill level of a
/// copy that holds less than its blur reaches ([LevelStrip.covers]). A layer
/// that a clip cuts short of the strip carries no levels
/// (`CornerPlace.levels`).
@internal
final class CopyLevelPasses extends PinnedPasses {
  const CopyLevelPasses._(
    super.filters,
    this.programs,
    this._strip,
    this._fills,
    this._readsRows,
  );

  /// The program of each of [filters], outermost first.
  final List<ShaderProgram> programs;

  final LevelStrip _strip;
  final FillDraws _fills;
  final bool _readsRows;

  /// What the passes draw over a layer of [size].
  LiquidGlassPassWork workOver(Size size) =>
      levelPassesWork(_strip, size, fills: _fills, rows: _readsRows);

  /// The programs the levels draw.
  static const List<ShaderProgram> levelPrograms = [
    ShaderProgram.copyLevels,
    ShaderProgram.copyLevelsCover,
    ShaderProgram.copyLevelsRows,
    ShaderProgram.copyLevelsFillRows,
    ShaderProgram.copyLevelsFillRowsCover,
  ];

  /// Whether the levels' programs are loaded; where they are not, starts
  /// loading them.
  static bool get ready {
    if (_ready) return true;
    var ready = true;
    for (final program in levelPrograms) {
      if (GlassShaderPrograms.load(program.key) == null) ready = false;
    }
    return _ready = ready;
  }

  // A loaded program stays loaded.
  static bool _ready = false;

  /// What draws [strip] under a copy whose top left lies at [at] of the
  /// layers, its fill levels' cells [fills] alone, or null where the program
  /// is not loaded yet. The cells left out pass the copy on: nothing reads
  /// them.
  static CopyLevelPasses? of(
    LevelStrip strip,
    Offset at, {
    FillDraws fills = allFillCells,
  }) => _of(
    strip.withGrid(_phaseOf(strip)),
    at,
    debugDrawsAllFillCells ? allFillCells : fills,
  );

  /// Whether every pass draws every cell of its fill levels, whatever reads
  /// them: what a test compares the cells drawn with.
  @visibleForTesting
  static bool debugDrawsAllFillCells = false;

  /// Whether the second pass reads every fill level whole, its rows drawn
  /// but unread: what a test compares the fill levels read as rows with.
  @visibleForTesting
  static bool debugReadsFillsWhole = false;

  // Where [strip]'s copy lies on the screen's grid up to whole periods of
  // the passes: a cell of level k starts on the grid every 2^k pixels and a
  // fill cell every stride of its level, so the passes draw the same strip
  // for any grid that many pixels on, as glass moving across the screen
  // passes it.
  static Offset _phaseOf(LevelStrip strip) {
    int joined(int period, int stride) =>
        stride > 0 ? period * stride ~/ _gcd(period, stride) : period;
    final period = joined(
      joined(1 << strip.last, strip.fillStride),
      strip.bandFillStride,
    );
    return Offset(strip.grid.dx % period, strip.grid.dy % period);
  }

  static int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

  /// What draws [strip] at its own grid, which [of] takes up to its period.
  @visibleForTesting
  static CopyLevelPasses? debugAtGrid(LevelStrip strip, Offset at) =>
      _of(strip, at, allFillCells);

  static CopyLevelPasses? _of(LevelStrip strip, Offset at, FillDraws fills) {
    final whole = debugReadsFillsWhole;
    final key = (strip, at, fills, whole);
    if (_cached[key] case final held?) return held;
    final shaders = {
      for (final program in levelPrograms)
        program: GlassShaderPrograms.sharedShader(program.key),
    };
    if (shaders.containsValue(null)) return null;
    if (_cached.length >= _mostHeld) _cached.clear();

    final corner = at.translate(strip.left, strip.top);
    final grid = strip.grid;
    final within = strip.band ?? Offset.zero & strip.copy;
    final rowsAt = corner.dx + strip.rowsAt;
    final readsRows = (strip.fillRows || strip.bandFillRows) && !whole;
    final outer = switch ((readsRows, strip.covers)) {
      (false, false) => ShaderProgram.copyLevels,
      (false, true) => ShaderProgram.copyLevelsCover,
      (true, false) => ShaderProgram.copyLevelsFillRows,
      (true, true) => ShaderProgram.copyLevelsFillRowsCover,
    };
    ui.ImageFilter pass(
      ShaderProgram program, {
      required double from,
      required double to,
      required bool fill,
      required Offset source,
      required double stride,
      required Rect bounds,
    }) {
      final shader = shaders[program]!;
      putUniform(shader, 'uStrip', [
        corner.dx,
        corner.dy,
        strip.fillColumns.toDouble(),
        strip.fillStride.toDouble(),
      ]);
      putUniform(shader, 'uBandFill', [
        strip.bandFillColumns.toDouble(),
        strip.bandFillStride.toDouble(),
      ]);
      putUniform(shader, 'uFillCells', _cellsLanes(fills.fill));
      putUniform(shader, 'uBandFillCells', _cellsLanes(fills.bandFill));
      putUniform(shader, 'uLevels', [
        strip.width.toDouble(),
        strip.height.toDouble(),
        strip.first.toDouble(),
        strip.last.toDouble(),
      ]);
      putUniform(shader, 'uGrid', [grid.dx, grid.dy]);
      putUniform(shader, 'uPass', [
        from,
        to,
        if (fill) 1 else 0,
        strip.reach.toDouble(),
      ]);
      if (program
          case ShaderProgram.copyLevelsFillRows ||
              ShaderProgram.copyLevelsFillRowsCover) {
        putUniform(shader, 'uFillRows', [
          if (strip.fillRows) rowsAt else 0,
          if (strip.bandFillRows) rowsAt + strip.fillRowColumns else 0,
        ]);
      }
      putUniform(shader, 'uSource', [source.dx, source.dy, stride]);
      putUniform(shader, 'uBounds', [
        bounds.left,
        bounds.top,
        bounds.right,
        bounds.bottom,
      ]);
      if (program
          case ShaderProgram.copyLevelsCover ||
              ShaderProgram.copyLevelsFillRowsCover) {
        putUniform(shader, 'uWithin', [
          within.left,
          within.top,
          within.right,
          within.bottom,
        ]);
      }
      // The shader holds other uniforms by the time a scene takes its
      // filter.
      return inputShaderFilterNow(shader);
    }

    final fine = pass(
      ShaderProgram.copyLevels,
      from: strip.first.toDouble(),
      to: coarseSourceLevel.toDouble(),
      fill: false,
      source: grid - at,
      stride: 1,
      bounds: within.shift(at).deflate(0.5),
    );
    if (strip.passes == 1) {
      return _cached[key] = CopyLevelPasses._(
        [fine],
        const [ShaderProgram.copyLevels],
        strip,
        fills,
        readsRows,
      );
    }
    const source = coarseSourceLevel;
    const stride = 1 << source;
    final base = Offset(
      corner.dx + strip.columnOf(source),
      at.dy + strip.cellsTop,
    );
    final sourceAt = Offset(
      stride * ((grid.dx / stride).floor() - base.dx),
      stride * ((grid.dy / stride).floor() - base.dy),
    );
    final sourceBounds = (base & strip.cellsOf(source)).inflate(0.5);
    final coarse = pass(
      outer,
      from: (source + 1).toDouble(),
      to: strip.last.toDouble(),
      fill: strip.fillStride > 0 || strip.bandFillStride > 0,
      source: sourceAt,
      stride: stride.toDouble(),
      bounds: sourceBounds,
    );
    if (strip.passes == 2) {
      return _cached[key] = CopyLevelPasses._(
        [coarse, fine],
        [outer, ShaderProgram.copyLevels],
        strip,
        fills,
        readsRows,
      );
    }
    final rowing = shaders[ShaderProgram.copyLevelsRows]!;
    putUniform(rowing, 'uRows', [
      rowsAt,
      corner.dy,
      strip.fillRowColumns.toDouble(),
      strip.fillStride.toDouble(),
    ]);
    putUniform(rowing, 'uBandRows', [
      strip.bandFillRowColumns.toDouble(),
      strip.bandFillStride.toDouble(),
    ]);
    putUniform(rowing, 'uFillCells', _cellsLanes(fills.fill));
    putUniform(rowing, 'uBandFillCells', _cellsLanes(fills.bandFill));
    putUniform(rowing, 'uGrid', [grid.dx, grid.dy]);
    putUniform(rowing, 'uSource', [
      sourceAt.dx,
      sourceAt.dy,
      stride.toDouble(),
    ]);
    putUniform(rowing, 'uBounds', [
      sourceBounds.left,
      sourceBounds.top,
      sourceBounds.right,
      sourceBounds.bottom,
    ]);
    final weighed = strip.covers ? within : _everything;
    putUniform(rowing, 'uWithin', [
      weighed.left,
      weighed.top,
      weighed.right,
      weighed.bottom,
    ]);
    final rows = inputShaderFilterNow(rowing);
    return _cached[key] = CopyLevelPasses._(
      [coarse, rows, fine],
      [outer, ShaderProgram.copyLevelsRows, ShaderProgram.copyLevels],
      strip,
      fills,
      readsRows,
    );
  }
}

// What the rows of a strip that weighs no pixel by how much of it lies
// inside the copy weigh whole: farther than any copy reaches.
const _everything = Rect.fromLTRB(
  -_everyCell,
  -_everyCell,
  _everyCell,
  _everyCell,
);

// The first and the last column and row of the fill cells a pass draws, as
// uFillCells takes them: every cell for null.
List<double> _cellsLanes(FillCells? cells) => switch (cells) {
  (:final left, :final top, :final right, :final bottom) => [
    left.toDouble(),
    top.toDouble(),
    right.toDouble(),
    bottom.toDouble(),
  ],
  null => const [-_everyCell, -_everyCell, _everyCell, _everyCell],
};

const double _everyCell = 65536;

// Chrome over a scroll keeps a copy's place, so its levels too; glass in the
// scroll comes back to its phases of the grid.
final _cached = <Object, CopyLevelPasses>{};

// A few reads in motion, each through the phases of its period.
const _mostHeld = 512;
