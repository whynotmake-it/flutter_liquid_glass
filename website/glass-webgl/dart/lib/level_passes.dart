import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

typedef LevelPass = ({String program, Map<String, List<double>> uniforms});

const double _every = 65536;

List<double> _cells(FillCells? cells) => switch (cells) {
  (:final left, :final top, :final right, :final bottom) => [
    left.toDouble(),
    top.toDouble(),
    right.toDouble(),
    bottom.toDouble(),
  ],
  null => const [-_every, -_every, _every, _every],
};

List<double> _edges(Rect rect) => [
  rect.left,
  rect.top,
  rect.right,
  rect.bottom,
];

/// The passes that draw [strip] beside a copy at [at], first drawn first,
/// with the uniforms `CopyLevelPasses` gives them.
List<LevelPass> levelPasses(
  LevelStrip strip,
  Offset at, {
  required Size texture,
  required FillDraws fills,
}) {
  final corner = at.translate(strip.left, strip.top);
  final grid = strip.grid;
  final within = strip.band ?? Offset.zero & strip.copy;
  final rowsAt = corner.dx + strip.rowsAt;
  final readsRows = strip.fillRows || strip.bandFillRows;

  LevelPass pass(
    ShaderProgram program, {
    required int from,
    required int to,
    required bool fill,
    required Offset source,
    required int stride,
    required Rect bounds,
  }) => (
    program: program.stem,
    uniforms: {
      'uSize': [texture.width, texture.height],
      'uStrip': [
        corner.dx,
        corner.dy,
        strip.fillColumns.toDouble(),
        strip.fillStride.toDouble(),
      ],
      'uBandFill': [
        strip.bandFillColumns.toDouble(),
        strip.bandFillStride.toDouble(),
      ],
      'uFillCells': _cells(fills.fill),
      'uBandFillCells': _cells(fills.bandFill),
      'uLevels': [
        strip.width.toDouble(),
        strip.height.toDouble(),
        strip.first.toDouble(),
        strip.last.toDouble(),
      ],
      'uGrid': [grid.dx, grid.dy],
      'uPass': [
        from.toDouble(),
        to.toDouble(),
        if (fill) 1 else 0,
        strip.reach.toDouble(),
      ],
      if (program
          case ShaderProgram.copyLevelsFillRows ||
              ShaderProgram.copyLevelsFillRowsCover)
        'uFillRows': [
          if (strip.fillRows) rowsAt else 0,
          if (strip.bandFillRows) rowsAt + strip.fillRowColumns else 0,
        ],
      'uSource': [source.dx, source.dy, stride.toDouble()],
      'uBounds': _edges(bounds),
      if (program
          case ShaderProgram.copyLevelsCover ||
              ShaderProgram.copyLevelsFillRowsCover)
        'uWithin': _edges(within),
    },
  );

  final fine = pass(
    ShaderProgram.copyLevels,
    from: strip.first,
    to: coarseSourceLevel,
    fill: false,
    source: grid - at,
    stride: 1,
    bounds: within.shift(at).deflate(0.5),
  );
  if (strip.passes == 1) return [fine];

  const stride = 1 << coarseSourceLevel;
  final base = Offset(
    corner.dx + strip.columnOf(coarseSourceLevel),
    at.dy + strip.cellsTop,
  );
  final source = Offset(
    stride * ((grid.dx / stride).floor() - base.dx),
    stride * ((grid.dy / stride).floor() - base.dy),
  );
  final sourceBounds = (base & strip.cellsOf(coarseSourceLevel)).inflate(0.5);
  final coarse = pass(
    switch ((readsRows, strip.covers)) {
      (false, false) => ShaderProgram.copyLevels,
      (false, true) => ShaderProgram.copyLevelsCover,
      (true, false) => ShaderProgram.copyLevelsFillRows,
      (true, true) => ShaderProgram.copyLevelsFillRowsCover,
    },
    from: coarseSourceLevel + 1,
    to: strip.last,
    fill: strip.fillStride > 0 || strip.bandFillStride > 0,
    source: source,
    stride: stride,
    bounds: sourceBounds,
  );
  if (strip.passes == 2) return [fine, coarse];

  return [
    fine,
    (
      program: ShaderProgram.copyLevelsRows.stem,
      uniforms: {
        'uSize': [texture.width, texture.height],
        'uRows': [
          rowsAt,
          corner.dy,
          strip.fillRowColumns.toDouble(),
          strip.fillStride.toDouble(),
        ],
        'uBandRows': [
          strip.bandFillRowColumns.toDouble(),
          strip.bandFillStride.toDouble(),
        ],
        'uFillCells': _cells(fills.fill),
        'uBandFillCells': _cells(fills.bandFill),
        'uGrid': [grid.dx, grid.dy],
        'uSource': [source.dx, source.dy, stride.toDouble()],
        'uBounds': _edges(sourceBounds),
        'uWithin': strip.covers
            ? _edges(within)
            : const [-_every, -_every, _every, _every],
      },
    ),
    coarse,
  ];
}
