import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/pinned_layer.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/warm_up.dart';

/// The programs only the composer's copies draw, each of which [warmCopies]
/// draws: a warm-up with no composer installed draws none of them.
@internal
const List<ShaderProgram> copyPrograms = [
  ShaderProgram.backdropFrost,
  ShaderProgram.backdropFrostSquare,
  ShaderProgram.backdropFrostAxis,
  ShaderProgram.copyLevels,
  ShaderProgram.copyLevelsCover,
];

/// What the composer adds to the warm-up (`warmLiquidGlassPipelines`): every
/// final shader as the filter of a read over a plain copy, one over copies
/// drawn through their levels, with and without a fill, Impeller's blur and
/// their frost in one pass and in a pass an axis, and a band's frost as a
/// backdrop filter and painted over a held image.
@internal
({
  List<ui.ImageFilter> filters,
  List<ui.FragmentShader> solids,
  Set<String> programs,
  List<CopyWarmUpLayer> firstRow,
})
warmCopies({
  required List<ui.ImageFilter> finals,
  required ui.Image atlas,
  required Size copySize,
  required List<VoidCallback> owned,
}) {
  final drawn = <String>{};
  final filters = <ui.ImageFilter>[];
  final solids = <ui.FragmentShader>[];
  final copy = _copyPicture(atlas, copySize);
  owned.add(copy.dispose);
  CopyLevelPasses? levelsOf(CopyLevels levels) => CopyLevelPasses.of(
    LevelStrip(
      levels,
      devicePixelRatio: 1,
      share: 1,
      copy: copySize,
      grid: Offset.zero,
    ),
    Offset.zero,
  );
  final reads = <_CopyRead>[
    for (final filter in finals)
      (filter: filter, levels: null, blur: null, frost: null),
    (
      filter: finals.first,
      levels: levelsOf(const CopyLevels(least: 1, most: 8, fill: 14)),
      blur: null,
      frost: CopyFrost.of(_frostSampling(copySize, 1)),
    ),
    (
      filter: finals.first,
      levels: levelsOf(const CopyLevels(least: 1, most: 1)),
      blur: ui.ImageFilter.blur(
        sigmaX: 2,
        sigmaY: 2,
        tileMode: glassBlurTileMode,
      ),
      frost: CopyFrost.of(_frostSampling(copySize, 3)),
    ),
  ];
  for (final read in reads) {
    if (read.levels != null) {
      drawn
        ..add(ShaderProgram.copyLevels.key)
        ..add(ShaderProgram.copyLevelsCover.key);
    }
    if (read.frost case final frost?) drawn.add(frost.program);
  }
  final band = GlassShaderPrograms.cached(
    ShaderProgram.backdropFrost.key,
  )?.fragmentShader();
  if (band != null) {
    owned.add(band.dispose);
    filters.add(frostFilter(_frostSampling(copySize, 4), null, band));
    solids.add(band);
    drawn.add(ShaderProgram.backdropFrost.key);
  }
  assert(
    drawn.every((key) => copyPrograms.any((program) => program.key == key)),
    'The copies draw only copy programs.',
  );
  return (
    filters: filters,
    solids: solids,
    programs: drawn,
    firstRow: [
      for (final read in reads) (cell) => _CopyReadLayer(cell, read, copy),
    ],
  );
}

/// A copy as a read holds one: [image] drawn in place of what lies under it.
ui.Picture _copyPicture(ui.Image image, Size copySize) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    image,
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    Offset.zero & copySize,
    Paint()
      ..blendMode = BlendMode.src
      ..filterQuality = FilterQuality.none,
  );
  return recorder.endRecording();
}

/// A frost of [sigma] over all of a cell's copy of [copySize] at its own
/// pixels.
FrostSampling _frostSampling(Size copySize, double sigma) => FrostSampling(
  size: copySize,
  bounds: (Offset.zero & copySize).deflate(0.5),
  frost: sigma,
  texelsPerFragment: 1,
  shown: Offset.zero & copySize,
);

/// The passes of one copy read: its final shader's filter, and what the
/// copy is drawn through under it.
typedef _CopyRead = ({
  ui.ImageFilter filter,
  CopyLevelPasses? levels,
  ui.ImageFilter? blur,
  CopyFrost? frost,
});

/// A copy read in [_bounds]: its filter pinned over [_copy] drawn through
/// its passes, as glass over a copy adds them to a scene.
final class _CopyReadLayer extends Layer {
  _CopyReadLayer(this._bounds, this._read, this._copy);

  final Rect _bounds;
  final _CopyRead _read;
  final ui.Picture _copy;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final origin = _bounds.topLeft;
    PinnedLayers.push(builder, _read.filter, origin, _bounds.size);
    drawThroughCopyPasses(
      builder,
      origin: origin,
      levels: _read.levels,
      levelSize: _bounds.size,
      blur: _read.blur,
      frost: _read.frost,
      copySize: _bounds.size,
      draw: () => builder.addPicture(origin, _copy),
    );
    builder.pop();
  }
}
