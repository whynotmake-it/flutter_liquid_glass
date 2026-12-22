import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/pinned_layer.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_filter.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_programs.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

/// The need of a copy `backdrop_frost.frag` frosts by [sigma] logical
/// pixels, or null where it cannot: shader frost is off, the renderer is not
/// Impeller (its program is built for Impeller alone), the frost is too wide
/// for it, or the program is not loaded yet.
@internal
CopyNeed? frostNeed(double sigma, {required double devicePixelRatio}) {
  if (!glassPolicy.shaderBlurs || !FullGlass.shaderFilters) {
    return null;
  }
  if (GlassShaderPrograms.load(ShaderProgram.backdropFrost.key) == null) {
    return null;
  }
  return CopyNeed.edgeFrost(
    sigma,
    devicePixelRatio: devicePixelRatio,
    maxShare: glassPolicy.maxCopyShare,
    fitShare: glassPolicy.maxFrostShare,
  );
}

/// Whether a band draws its law, the blur its mask narrows and its fill:
/// from the levels beside a copy ([bandNeed]) or from reads of its backdrop.
/// Not where shader frost is off, the renderer is not Impeller or the
/// programs are not loaded yet: there every read of a band, a copy Impeller
/// filtered or its backdrop, frosts by the mask's alpha over one blur, so a
/// band looks the same in a frame whichever way it reads.
@internal
bool get bandLawDrawn =>
    glassPolicy.shaderBlurs &&
    FullGlass.shaderFilters &&
    GlassShaderPrograms.load(ShaderProgram.backdropBand.key) != null &&
    CopyLevelPasses.ready;

/// The need of a copy `backdrop_band.frag` draws [band]'s frost from, out of
/// the levels beside it, or null where the band does not draw its law
/// ([bandLawDrawn]).
///
/// The levels run from the blur where the band's mask is least to all of
/// it, with a level of the band's fill. The copy holds the band alone: as
/// iOS 27's scroll edge does, the blur and the fill read nothing past the
/// band's edges and weigh what they read inside them as a whole.
///
/// NEAR: a band shown before the programs load, which the warm-up loads,
/// frosts as the baked filter does for those frames, by the mask's alpha
/// over one blur with no fill, and from its levels after. The policy and
/// the platform do not change while it shows, so that is the one change of
/// look it has.
@internal
CopyNeed? bandNeed(
  LiquidGlassFrostBand band, {
  required double devicePixelRatio,
}) {
  if (!bandLawDrawn) return null;
  final whole = band.sigma;
  return CopyNeed.levelled(
    CopyLevels(
      least: whole * band.taperAt(band.leastMask),
      most: whole,
      bandFill: band.fill.fills ? band.fill.sigma : 0,
      margin: 0,
    ),
    devicePixelRatio: devicePixelRatio,
    maxShare: glassPolicy.maxCopyShare,
    fittedBlur: true,
  );
}

/// Records an image copy as a backdrop filter over its part of the screen
/// draws it: frosted by `backdrop_frost.frag` where a frost is given, or as
/// the copy holds it, filtered already. It owns the frost's shader.
@internal
final class ImageFilterRecorder {
  ui.FragmentShader? _shader;
  ui.FragmentShader? _bandShader;

  /// The part [shown] of [copy], in screen coordinates, drawn into
  /// coordinates that [screenToLocal] takes the screen's to: frosted by
  /// [frost] where given, cut to [outline], in the drawn coordinates, where
  /// there is one, and dissolving into what lies under it between the
  /// screen's logical rows of [dissolve]. The frost reads the copy no further
  /// than [cut] (`ImagePlace.frostSampling`).
  ui.Picture record(
    ImageCopy copy,
    Rect shown,
    Matrix4 screenToLocal, {
    LiquidGlassFrostFilterEffect? frost,
    Path? outline,
    FrostDissolve dissolve = FrostDissolve.none,
    DeviceBox? cut,
  }) => switch (frost) {
    final frost? => _recordFrostedCopy(
      copy,
      shown,
      screenToLocal,
      frost: frost,
      shader: _shader ??= newFrostShader(),
      outline: outline,
      dissolve: dissolve,
      cut: cut,
    ),
    null => _recordFilteredCopy(
      copy,
      shown,
      screenToLocal,
      outline: outline,
      dissolve: dissolve,
    ),
  };

  /// The part [shown] of [copy], in screen coordinates, drawn into
  /// coordinates that [screenToLocal] takes the screen's to as
  /// `backdrop_band.frag` draws [frost] from the copy and the levels beside
  /// it, its mask's rows [dissolve] in the screen's logical rows, reading the
  /// copy no further than [cut] (`ImagePlace.frostSampling`).
  ui.Picture recordBand(
    ImageCopy copy,
    Rect shown,
    Matrix4 screenToLocal, {
    required BandFrost frost,
    FrostDissolve dissolve = FrostDissolve.none,
    DeviceBox? cut,
  }) {
    final shader = _bandShader ??= newBandShader();
    final read = copy.readOf(shown);
    _setBand(
      shader,
      read.bandSampling(dissolve: dissolve, cut: cut),
      frost,
    );
    shader.setImageSampler(0, copy.image, filterQuality: FilterQuality.low);
    if (!kReleaseMode) GlassWork.pictures++;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..transform(screenToLocal.storage);
    read.toImage(canvas);
    canvas.drawRect(
      read.source,
      Paint()
        ..shader = shader
        ..isAntiAlias = false,
    );
    return recorder.endRecording();
  }

  /// The part [shown] of [copy], in screen coordinates, drawn into
  /// coordinates that [screenToLocal] takes the screen's to, through the filter
  /// [filterFor] makes for where [shown] lies in the fragments it filters:
  /// the copy's own pixels, counted from its corner. The copy is filtered
  /// once into an image of its own, which the picture draws.
  ui.Picture recordShaded(
    ImageCopy copy,
    Rect shown,
    Matrix4 screenToLocal,
    ui.ImageFilter Function(Rect shown) filterFor,
  ) {
    final source = copy.readOf(copy.rect).source;
    final size = source.size;
    final filter = filterFor(
      copy.place.texelsOf(shown).shift(-source.topLeft),
    );
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..saveLayer(Offset.zero & size, Paint()..imageFilter = filter)
      ..drawImageRect(copy.image, source, Offset.zero & size, _asIs)
      ..restore();
    final filtered = recorder.endRecording();
    final image = filtered.toImageSync(size.width.ceil(), size.height.ceil());
    filtered.dispose();
    if (!kReleaseMode) GlassWork.pictures++;
    final drawn = ui.PictureRecorder();
    Canvas(drawn)
      ..transform(screenToLocal.storage)
      ..clipRect(shown, doAntiAlias: false)
      ..drawImageRect(image, Offset.zero & size, copy.rect, _asIs);
    image.dispose();
    return drawn.endRecording();
  }

  /// The part [shown] of [copy], in screen coordinates, drawn through
  /// [color] over what lies under it, cut to [shown] at whole pixels as a
  /// backdrop filter of the color in a clip draws it, into the coordinates
  /// [screenToLocal] maps the screen's to.
  ///
  /// The whole copy is drawn and the clip cuts it: an image whose edge lies
  /// inside a pixel covers that pixel in part under Impeller's multisampling,
  /// whether or not the paint antialiases. Its pixels are filtered for the
  /// coarser copies that draw the picture too, as [_asIs] says.
  ui.Picture recordColored(
    ImageCopy copy,
    Rect shown,
    Matrix4 screenToLocal,
    ui.ColorFilter color,
  ) {
    if (!kReleaseMode) GlassWork.pictures++;
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..transform(screenToLocal.storage)
      ..clipRect(shown, doAntiAlias: false)
      ..drawImageRect(
        copy.image,
        copy.readOf(copy.rect).source,
        copy.rect,
        Paint()
          ..colorFilter = color
          ..filterQuality = FilterQuality.low
          ..isAntiAlias = false,
      );
    return recorder.endRecording();
  }

  /// Lets go of the frost's and the band's shaders.
  void dispose() {
    _shader?.dispose();
    _shader = null;
    _bandShader?.dispose();
    _bandShader = null;
  }
}

// A copy's pixels drawn as they are. A coarser copy of what lies under glass
// draws the picture too, and its pixels fall between the picture's: filtered,
// each is the mean of those around it, where the nearest one lies half a pixel
// off, to a side the last digits decide.
final _asIs = Paint()
  ..blendMode = BlendMode.src
  ..filterQuality = FilterQuality.low;

// A filtered [copy] drawn into coordinates that [screenToLocal] takes the
// screen's to: the part [shown], in screen coordinates, cut to [outline], in
// the drawn coordinates, when there is one.
//
// The copy already holds the filtered backdrop composited over the
// backdrop: it replaces what lies under it. With a [dissolve], in the
// screen's logical rows, it dissolves into what lies under it between the
// rows.
ui.Picture _recordFilteredCopy(
  ImageCopy copy,
  Rect shown,
  Matrix4 screenToLocal, {
  Path? outline,
  FrostDissolve dissolve = FrostDissolve.none,
}) {
  if (!kReleaseMode) GlassWork.pictures++;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (outline != null) canvas.clipPath(outline);
  canvas.transform(screenToLocal.storage);
  if (dissolve.isNone) {
    canvas.drawImageRect(copy.image, copy.readOf(shown).source, shown, _asIs);
  } else {
    // No bounds: a layer cut to the part would cover the pixel its edge
    // splits only in part, where the copy drawn alone replaces it.
    canvas
      ..saveLayer(null, Paint())
      ..drawImageRect(copy.image, copy.readOf(shown).source, shown, _asIs);
    paintFrostDissolve(canvas, shown, dissolve);
    canvas.restore();
  }
  return recorder.endRecording();
}

/// The shader `backdrop_frost.frag` frosts with; its owner disposes it.
@internal
ui.FragmentShader newFrostShader() =>
    GlassShaderPrograms.cached(ShaderProgram.backdropFrost.key)!
        .fragmentShader();

/// The shader `backdrop_band.frag` draws a band's frost with; its owner
/// disposes it.
@internal
ui.FragmentShader newBandShader() =>
    GlassShaderPrograms.cached(ShaderProgram.backdropBand.key)!
        .fragmentShader();

/// What `backdrop_band.frag` draws of a band from a copy beside the copy's
/// sampling: the sigma, in the copy's pixels, of its blur where its mask is
/// whole, its color matrix, the levels the copy carries
/// ([PlacedCopy.bandLanes]), how it mixes its fill in ([bandFillOf]) and
/// where it reads the fill ([bandFillLanes]).
@internal
typedef BandFrost = ({
  double sigma,
  List<double>? colorMatrix,
  List<double> levels,
  List<double> fill,
  List<double> fillAt,
});

/// How [band] mixes its fill in, as `bandFillMix` takes it: how far a
/// channel moves toward the fill where it is lighter and where it is darker,
/// how much of the result the fill covers, and 1 where all three fall with
/// the mask, 0 where they hold.
@internal
List<double> bandFillOf(LiquidGlassFrostBand band) {
  final fill = band.fill;
  if (!fill.fills) return const [0, 0, 0, 0];
  return [
    clampDouble(fill.lighten, 0, 1),
    clampDouble(fill.darken, 0, 1),
    clampDouble(fill.cover, 0, 1),
    if (band.fillFollowsMask) 1 else 0,
  ];
}

/// What `backdrop_band.frag` draws of [band] from [copy], on a screen of
/// [devicePixelRatio].
@internal
BandFrost bandFrostOf(
  LiquidGlassFrostBand band,
  PlacedCopy copy, {
  required double devicePixelRatio,
}) => (
  sigma: band.sigma * devicePixelRatio / copy.place.share,
  colorMatrix: band.colorMatrix,
  levels: copy.bandLanes,
  fill: bandFillOf(band),
  fillAt: band.fill.fills
      ? bandFillLanes(copy.place.levels, at: copy.place.levelAt)
      : const [0, 0, 0],
);

/// The filter that draws [frost] as [sampling] says.
@internal
ui.ImageFilter bandFilter(
  FrostSampling sampling,
  BandFrost frost,
  ui.FragmentShader shader,
) {
  _setBand(shader, sampling, frost);
  return inputShaderFilterNow(shader);
}

// [frost] drawn from the unblurred [copy] by [shader], into
// coordinates that [screenToLocal] takes the screen's to: the part [shown],
// in screen coordinates, cut to [outline], in the drawn coordinates, when
// there is one.
//
// A rect drawn in the copy image's pixels, so that the shader's fragment
// coordinate is the pixel of the image it frosts around.
ui.Picture _recordFrostedCopy(
  ImageCopy copy,
  Rect shown,
  Matrix4 screenToLocal, {
  required LiquidGlassFrostFilterEffect frost,
  required ui.FragmentShader shader,
  Path? outline,
  FrostDissolve dissolve = FrostDissolve.none,
  DeviceBox? cut,
}) {
  final read = copy.readOf(shown);
  _setFrost(
    shader,
    read.frostSampling(frost.sigma, dissolve: dissolve, cut: cut),
    frost.colorMatrix,
  );
  shader.setImageSampler(0, copy.image, filterQuality: FilterQuality.low);
  if (!kReleaseMode) GlassWork.pictures++;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (outline != null) canvas.clipPath(outline);
  canvas.transform(screenToLocal.storage);
  read.toImage(canvas);
  final source = read.source;
  final paint = Paint()
    ..shader = shader
    ..isAntiAlias = false;
  canvas.drawRect(source, paint);
  return recorder.endRecording();
}

/// The filter that frosts as [sampling] says, through [colorMatrix].
@internal
ui.ImageFilter frostFilter(
  FrostSampling sampling,
  List<double>? colorMatrix,
  ui.FragmentShader shader,
) {
  _setFrost(shader, sampling, colorMatrix);
  return inputShaderFilterNow(shader);
}

/// The frost drawn into a copy at the copy's own pixels: the layers the
/// copy is drawn in, one with the whole frost for its filter or one for
/// each axis of it.
@internal
final class CopyFrost extends PinnedPasses {
  const CopyFrost._(super.filters, this.program, {required this.reads});

  /// What frosts a layer as [sampling] says, or null before its program is
  /// loaded: one pass of nine reads, a pass an axis over every pixel of the
  /// copy the frost reaches, or sparse taps for a frost too wide for eight
  /// pairs of them ([frostLatticeOf]).
  static CopyFrost? of(FrostSampling sampling) {
    final shader = GlassShaderPrograms.sharedShader(
      ShaderProgram.backdropFrost.key,
    );
    if (shader == null) return null;
    if (_inPlaceFilters[sampling] case final held?) return held;
    if (_inPlaceFilters.length >= 32) _inPlaceFilters.clear();
    final lattice = _latticeOf(sampling);
    if (lattice != null) return _inPlaceFilters[sampling] = lattice;
    _setFrost(shader, sampling, null);
    // The one shader holds other uniforms by the time a scene takes this.
    final sparse = CopyFrost._(
      [inputShaderFilterNow(shader)],
      ShaderProgram.backdropFrost.key,
      reads: _sparseTaps,
    );
    // Sparse taps that stand in until the lattice's program loads are not
    // kept.
    final standsIn = frostLatticeOf(sampling.frost) != null;
    return standsIn ? sparse : _inPlaceFilters[sampling] = sparse;
  }

  /// The asset key of the program that draws the frost.
  final String program;

  /// The texels each pass reads for a pixel.
  final int reads;

  /// What the passes draw over a copy of [size].
  LiquidGlassPassWork workOver(Size size) {
    var work = const LiquidGlassPassWork();
    for (var i = 0; i < filters.length; i++) {
      work += passOver(size, reads: reads);
    }
    return work;
  }
}

/// What a copy holds of a frost drawn into it at its own pixels: the layers
/// that draw it, and the frost they draw.
@internal
typedef InPlaceFrost = ({CopyFrost? filter, double sigma});

/// What frosts the copy at [place] at its own pixels for Impeller's blur by
/// the frost its layout holds there ([CopyPlace.baked]), and the frost the
/// copy then holds.
///
/// The one place a copy comes to hold a frost: that frost where a filter
/// draws it, none where there is none to hold or the frost's program is not
/// loaded yet, and the glass over the copy frosts it fragment by fragment.
@internal
InPlaceFrost frostInPlace(CopyPlace place) {
  final sigma = place.baked;
  if (sigma <= 0) return (filter: null, sigma: 0);
  final filter = CopyFrost.of(place.inPlace);
  return (filter: filter, sigma: filter == null ? 0 : sigma);
}

/// The reads of one axis of the frost drawn into a copy by [frost] of the
/// copy's pixels, seen from the center of a pixel: where each lies, in
/// pixels from it, and its weight; eight of each, the ones a narrower frost
/// leaves out weighing nothing. The weights add up to one.
///
/// The one place the frost's shape is worked out. It is a Gaussian over the
/// copy's own pixels, every one it reaches weighed: three, four, six or
/// eight reads, by the frost's width, each standing for two pixels and read
/// between them by their weights. A sparse frost reads a few points of a
/// wide Gaussian, so a bright point under it comes out as that many points
/// and an edge as steps: on the iPhone stars under clear glass were small
/// flowers and a crescent had stairs.
///
/// Every weight is cut by the Gaussian's value at the edge of the pixels
/// read, so nothing steps where a pixel enters or leaves them. The cut
/// narrows the Gaussian, so the one weighed is as much wider as makes what
/// is left the width asked; the widest the pixels read can hold is what the
/// cut leaves of a flat one, and a frost that asks for more gets that.
/// [frost] is what a bilinear read of the copy leaves for the taps;
/// [bilinearTapVariance] more is the Gaussian over the pixels themselves.
@internal
({List<double> offsets, List<double> weights}) latticeTaps(double frost) {
  if (_tapsOf[frost] case final held?) return held;
  if (_tapsOf.length >= 32) _tapsOf.clear();
  return _tapsOf[frost] = _latticeTaps(frost);
}

final _tapsOf = <double, ({List<double> offsets, List<double> weights})>{};

({List<double> offsets, List<double> weights}) _latticeTaps(double frost) {
  final wide = frost * frost + bilinearTapVariance;
  final pairs = latticePairsOf(frost) ?? latticeMostPairs;
  final edge = pairs * pairs;
  // The weight of the pixel [pixel] from the center under exp(k x^2) cut at
  // the edge; as k goes to nothing, the parabola the cut leaves of a flat
  // Gaussian.
  double weightAt(int pixel, double k) => k == 0
      ? (edge - pixel * pixel).toDouble()
      : max(exp(k * pixel * pixel) - exp(k * edge), 0);
  double widthOf(double k) {
    var total = 0.0;
    var spread = 0.0;
    for (var pixel = 1 - pairs; pixel < pairs; pixel++) {
      final weight = weightAt(pixel, k);
      total += weight;
      spread += weight * pixel * pixel;
    }
    return spread / total;
  }

  // The flatter the Gaussian, the wider what the cut leaves of it.
  var k = 0.0;
  if (widthOf(0) > wide) {
    var narrow = -64.0;
    var flat = 0.0;
    for (var i = 0; i < 48; i++) {
      final middle = (narrow + flat) / 2;
      if (widthOf(middle) < wide) {
        narrow = middle;
      } else {
        flat = middle;
      }
    }
    k = (narrow + flat) / 2;
  }
  final offsets = List<double>.filled(latticeMostPairs, 0);
  final weights = List<double>.filled(latticeMostPairs, 0);
  var total = 0.0;
  for (var i = 0; i < pairs; i++) {
    final first = 2 * i - (pairs - 1);
    final near = weightAt(first, k);
    final far = weightAt(first + 1, k);
    final both = near + far;
    offsets[i] = first + far / max(both, 1e-6);
    weights[i] = both;
    total += both;
  }
  for (var i = 0; i < pairs; i++) {
    weights[i] /= total;
  }
  return (offsets: offsets, weights: weights);
}

// The frost of [sampling] over every pixel of the copy it reaches, or null
// where the sparse taps draw it: a frost too wide for eight pairs of the
// copy's pixels, and before the program is loaded.
//
// A frost of three pairs is one pass of nine reads. A wider one is a pass
// along x and one along y over what it left: its weights are a product of
// the axes', so they draw the same square with 2 n reads for n * n, 12 a
// pixel of the copy for 36 at six pairs. Every pixel of a copy frosted at
// its own pixels takes the same weights, so the programs are their reads.
CopyFrost? _latticeOf(FrostSampling sampling) {
  final FrostSampling(:size, :bounds, :frost) = sampling;
  final lattice = frostLatticeOf(frost);
  if (lattice == null) return null;
  final square = lattice == FrostLattice.square;
  final key = square
      ? ShaderProgram.backdropFrostSquare.key
      : ShaderProgram.backdropFrostAxis.key;
  final shader = GlassShaderPrograms.sharedShader(key);
  if (shader == null) return null;
  final taps = latticeTaps(frost);
  // The uniforms by name: [rest] holds each one the pass has beside the
  // copy's size and bounds.
  ui.ImageFilter pass(Map<String, List<double>> rest) {
    putUniform(shader, 'uSize', [size.width, size.height]);
    putUniform(shader, 'uBounds', [
      bounds.left,
      bounds.top,
      bounds.right,
      bounds.bottom,
    ]);
    for (final MapEntry(key: name, value: values) in rest.entries) {
      putUniform(shader, name, values);
    }
    // The one shader holds other uniforms by the time a scene takes this.
    return inputShaderFilterNow(shader);
  }

  final passes = switch (lattice) {
    FrostLattice.square => [
      pass({
        'uOffsets': [...taps.offsets.take(latticeSquarePairs)],
        'uWeights': [...taps.weights.take(latticeSquarePairs)],
      }),
    ],
    FrostLattice.axes => [
      for (final axis in const [
        [0.0, 1.0],
        [1.0, 0.0],
      ])
        pass({
          'uAxis': axis,
          'uOffsets': taps.offsets,
          'uWeights': taps.weights,
        }),
    ],
  };
  assert(
    passes.length == lattice.passes,
    'FrostLattice.passes counts the passes a ${lattice.name} frost builds',
  );
  return CopyFrost._(
    passes,
    key,
    reads: square ? latticeSquarePairs * latticeSquarePairs : latticeMostPairs,
  );
}

// The most taps backdrop_frost.frag reads a pixel of a sparse frost
// (frost.glsl's frostSixteen).
const _sparseTaps = 16;

// Chrome over a scroll keeps a copy's place, so its filter too.
final _inPlaceFilters = <FrostSampling, CopyFrost>{};

// Where backdrop_frost.frag takes each uniform, read from the program by
// name: its instances share one layout.
final class _FrostLayout {
  _FrostLayout(ui.FragmentShader shader)
    : size = uniformAt(shader, 'uSize'),
      bounds = uniformAt(shader, 'uBounds'),
      frost = uniformAt(shader, 'uFrost'),
      scale = uniformAt(shader, 'uScale'),
      shown = uniformAt(shader, 'uShown'),
      matrix = uniformAt(shader, 'uMatrix'),
      offset = uniformAt(shader, 'uOffset'),
      dissolve = uniformAt(shader, 'uDissolve'),
      origin = uniformAt(shader, 'uOrigin');

  final int size;
  final int bounds;
  final int frost;
  final int scale;
  final int shown;
  final int matrix;
  final int offset;
  final int dissolve;
  final int origin;
}

_FrostLayout? _frostLayout;

// The uniforms of backdrop_frost.frag.
void _setFrost(
  ui.FragmentShader shader,
  FrostSampling sampling,
  List<double>? colorMatrix,
) {
  final FrostSampling(
    :size,
    :bounds,
    frost: taps,
    :texelsPerFragment,
    :shown,
    :dissolve,
    :origin,
  ) = sampling;
  final m = colorMatrix ?? identityColorMatrix;
  final layout = _frostLayout ??= _FrostLayout(shader);
  putFloats(shader, layout.size, [size.width, size.height]);
  putFloats(shader, layout.bounds, [
    bounds.left,
    bounds.top,
    bounds.right,
    bounds.bottom,
  ]);
  putFloats(shader, layout.frost, [taps]);
  putFloats(shader, layout.scale, [texelsPerFragment]);
  putFloats(shader, layout.shown, [
    shown.left,
    shown.top,
    shown.right,
    shown.bottom,
  ]);
  putFloats(shader, layout.matrix, [
    for (var column = 0; column < 4; column++)
      for (var row = 0; row < 4; row++) m[row * 5 + column],
  ]);
  putFloats(shader, layout.offset, [
    for (var row = 0; row < 4; row++) m[row * 5 + 4] / 255,
  ]);
  putFloats(shader, layout.dissolve, [
    dissolve.whole,
    dissolve.gone,
    dissolve.floor,
  ]);
  putFloats(shader, layout.origin, [origin.dx, origin.dy]);
}

// Where backdrop_band.frag takes each uniform block, read from the program
// by name: its instances share one layout.
final class _BandLayout {
  _BandLayout(ui.FragmentShader shader)
    : size = uniformAt(shader, 'uSize'),
      band = uniformAt(shader, 'uBandFrost'),
      copy = uniformAt(shader, 'uCopy'),
      origin = uniformAt(shader, 'uOrigin');

  final int size;
  final int band;
  final int copy;
  final int origin;
}

_BandLayout? _bandLayout;

// The uniforms of backdrop_band.frag.
void _setBand(
  ui.FragmentShader shader,
  FrostSampling sampling,
  BandFrost frost,
) {
  final FrostSampling(
    :size,
    :bounds,
    :texelsPerFragment,
    :shown,
    :dissolve,
    :origin,
  ) = sampling;
  final m = frost.colorMatrix ?? identityColorMatrix;
  List<double> column(int at) => [
    for (var row = 0; row < 4; row++) m[row * 5 + at],
  ];
  final layout = _bandLayout ??= _BandLayout(shader);
  putFloats(shader, layout.size, [size.width, size.height]);
  putLanes(shader, layout.band, BandFrostLane.values, {
    BandFrostLane.fromRed: column(0),
    BandFrostLane.fromGreen: column(1),
    BandFrostLane.fromBlue: column(2),
    BandFrostLane.fromAlpha: column(3),
    BandFrostLane.offset: [
      for (var row = 0; row < 4; row++) m[row * 5 + 4] / 255,
    ],
    BandFrostLane.bounds: [
      bounds.left,
      bounds.top,
      bounds.right,
      bounds.bottom,
    ],
    BandFrostLane.shown: [shown.left, shown.top, shown.right, shown.bottom],
    BandFrostLane.taper: dissolve.taper.stops,
    BandFrostLane.rows: [dissolve.whole, dissolve.gone, dissolve.floor],
    BandFrostLane.fadesOut: [if (dissolve.fadesOut) 1 else 0],
    BandFrostLane.scale: [texelsPerFragment],
    BandFrostLane.sigma: [frost.sigma],
    BandFrostLane.fill: frost.fill,
    BandFrostLane.fillAt: frost.fillAt,
  });
  putFloats(shader, layout.copy, frost.levels);
  putFloats(shader, layout.origin, [origin.dx, origin.dy]);
}
