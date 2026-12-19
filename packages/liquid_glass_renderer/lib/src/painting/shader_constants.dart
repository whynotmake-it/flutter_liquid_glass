import 'dart:math';

import 'package:meta/meta.dart';

/// A layer draws this many glass shapes in one cluster, the shapes whose
/// edges reach the same 16-pixel tile of the layer, and any number of
/// clusters; a field whose shapes carry their own appearances is one draw, so
/// it holds this many in all. Shapes beyond it are not drawn and debug builds
/// print a warning. Split the glass across several layers to draw more.
const int geometryMaxShapesPerDraw = 16;

/// The edge distance of a geometry atlas's outside tile: past every
/// outward reach, and within a 16-bit float.
@internal
const double kFarOutside = -4096;

/// The edge distance of a geometry atlas's deep tile: past every inward
/// reach, and within a 16-bit float.
@internal
const double kDeepInward = 4096;

@internal
enum RawShapeType {
  // 0 is no shape, which the CPU never encodes.
  squircle(1),
  ellipse(2),
  roundedRectangle(3),

  /// A squircle whose two bottom corners have a different radius from its two
  /// top ones, drawn as two halves that meet on the split line (sdf.glsl's
  /// resolvePairHalf).
  squirclePair(4);

  const RawShapeType(this.shaderIndex);

  final double shaderIndex;

  String get _macro => 'SHAPE_${_screaming(name)}';
}

/// `LiquidGlassField.opticalCornerScale`.
@internal
const double opticalCornerRadiusScale = 1.5;

/// The most pairs of a copy's pixels a frost over every pixel of it reads
/// along an axis: the reads of `backdrop_frost_axis.frag`.
@internal
const int latticeMostPairs = 8;

/// The pairs of a copy's pixels the square lattice reads along each axis:
/// the reads of `backdrop_frost_square.frag`.
@internal
const int latticeSquarePairs = 3;

/// How far a smooth union lowers the distance below its nearest member, at
/// most, per unit of its blend radius: the fold `gpu/sdf.glsl` draws, which
/// the tiler, the atlas pages and a group's bounds reach past by.
@internal
const double smoothUnionDepth = 0.25;

/// The edge of a tile of a geometry atlas, in buffer pixels.
@internal
const int atlasTileSize = 16;

/// What the ramp of a quad of a geometry atlas says (gpu/tile_fill.glsl,
/// gpu/tile_shapes_fragment.glsl), in its first float.
@internal
abstract final class AtlasRamp {
  /// A quad at or above this writes constants: a tile wholly outside or deep
  /// inside, or the atlas's table.
  static const double fill = 128;

  /// A strip at or above this, less it, names the first of a run of shape
  /// rows; below, its four floats list the rows it evaluates.
  static const double run = 64;

  /// Added to a listed row where it starts its blend group.
  static const double startsGroup = geometryMaxShapesPerDraw * 1.0;

  /// A listed row past the last.
  static const double none = geometryMaxShapesPerDraw * 2.0;
}

/// The floats of a shape's row of the geometry draw, as the GPU shaders read
/// them in three vec4s: its primitive, its inverse basis, its placement.
@internal
enum ShapeLane {
  type,
  width,
  height,

  /// The corner radius as the shape asks for it, a pair's top one: every
  /// reader clamps it to half the shorter side (`_ShapeBounds.of`,
  /// `sdf.glsl`), since a pair's corner can be as tall as its box.
  radius,
  inverseXX,
  inverseXY,
  inverseYX,
  inverseYY,
  centerX,
  centerY,
  distanceScale,

  /// The blend group's radius, negative (less one) where the shape starts
  /// its group.
  blendMarker,
}

/// The floats of a row of [lanes], in their order, from [values], which
/// names each lane once.
@internal
List<double> laneRow<L extends Enum>(List<L> lanes, Map<L, double> values) {
  assert(values.length == lanes.length, 'every lane of the row, once');
  return [for (final lane in lanes) values[lane]!];
}

/// The floats of a rounded superellipse's row (`sdfSquircle`), in three
/// vec4s: degrees and `1 - cos(span)` of its two octants, their circle
/// centers, their semi-axes and circle radii. A pair's bottom half holds its
/// bottom radius in [topAxis].
@internal
enum SquircleLane {
  topDegree,
  rightDegree,
  topSpan,
  rightSpan,
  topCenterX,
  topCenterY,
  rightCenterX,
  rightCenterY,
  topAxis,
  rightAxis,
  topRadius,
  rightRadius,
}

/// The glint's profile, which the final shader and fake glass draw and the
/// reach of glass's geometry follows.
///
/// iOS 27 recolors the glint, measured on the pinned solid-palette probes in
/// both appearances: it mixes the lit face toward a bright target whose
/// luminance sits above SDR white and whose chroma is the face's amplified.
@internal
abstract final class GlassGlint {
  /// The weight of the faint bleed inward of the glint line: a fifth of the
  /// line's.
  static const double bleed = 0.21;

  /// How many glint widths deep the bleed reaches.
  static const double bleedReach = 4;

  /// The line's strength at a glint of 1: the simulator captures give a
  /// mix weight of 0.14, and an iPhone renders the same glass 1.8 times
  /// stronger.
  static const double peak = 0.252;

  /// The luminance of the target the direct model's glint pulls toward.
  static const double directLuminance = 1.6;

  /// How strongly the direct model's glint amplifies the face's chroma.
  static const double directVibrancy = 2.85;
}

/// The rim the direct color model draws, a fit to iOS 27 captures (the iOS 27
/// recipes light a rim of their own): the glint inside the silhouette, the
/// dark contour outside it and the inner bevel shadow, in logical pixels.
@internal
abstract final class GlassRim {
  /// Width of the glint line inward from the silhouette, in logical pixels.
  static const double glintWidth = 1.2;

  /// Angular spread of the glint: `0.5`, measured on iOS 27, fades it
  /// linearly with the normal's component perpendicular to the light axis.
  static const double glintWrap = 0.5;

  /// Energy of the glint opposite the light-facing rim, relative to it.
  static const double glintOppositeStrength = 1;

  /// Width of the dark contour outside the silhouette, in logical pixels.
  static const double contourWidth = 0.75;

  /// Distance over which the inner bevel shadow fades inward, in logical
  /// pixels.
  static const double bevelShadowDepth = 16;

  /// Displacement of the inner bevel shadow along the light, in logical
  /// pixels.
  static const double bevelShadowOffset = 6;

  /// How strongly the inner bevel shadow follows the light direction.
  static const double bevelShadowDirectionality = 0.5;

  /// The least strength of an inner bevel shadow that is drawn.
  static const double leastBevelShadowStrength = 0.001;
}

/// How far the final shader shifts the backdrop at a glass's edge, which the
/// reach of the copy it reads follows: the settings' refraction, capped by
/// the shape's size. The caps are in half the shape's shorter side.
@internal
abstract final class GlassShift {
  /// How deep the bevel of glass whose refraction fits its shape reaches at
  /// most, as iOS 27 regular glass's: a quarter of the shorter side.
  static const double fittedBevel = 0.5;

  /// How far glass whose refraction fits its shape shifts the backdrop at
  /// most: to the shape's center line.
  static const double fittedShift = 1;

  /// How deep the bevel of clear glass reaches at most: 0.36 of the shorter
  /// side.
  static const double clearBevel = 0.72;

  /// How far clear glass shifts the backdrop at most: 0.65 of the shorter
  /// side, past the center line of a small shape.
  static const double clearShift = 1.3;

  /// The fraction of the dispersion the outer colors move apart by.
  static const double dispersionSpread = 0.5;

  /// The shorter side, in logical pixels, past which glass whose shapes
  /// turn to their center (ShapeSet.centerTurn) leans its optical normals
  /// toward the center: iOS 27 regular glass past a control's 64 points.
  static const double leanAbove = 64;
}

/// The widest frost, in pixels of the copy, eight taps serve
/// (`frostEight` in frost.glsl): past it they speckle, and sixteen take over.
@internal
const double frostEightMost = 2.8;

/// The offsets of `frostEight`'s taps (frost.glsl), in sigmas: centered and
/// scaled to a variance of one.
@internal
const List<(double, double)> frostEightTaps = [
  (0.48914, 0.12110),
  (-0.36984, 0.56920),
  (0.19721, -0.76661),
  (0.79118, 0.99744),
  (-1.18410, -0.10946),
  (1.44405, -0.72160),
  (-0.36967, 1.94006),
  (-0.99796, -2.03012),
];

/// The offsets of `frostSixteen`'s taps (frost.glsl), as [frostEightTaps].
@internal
const List<(double, double)> frostSixteenTaps = [
  (0.29397, 0.08599),
  (-0.29282, 0.38966),
  (0.09030, -0.50235),
  (0.47182, 0.65096),
  (-0.77215, -0.05743),
  (0.82330, -0.41313),
  (-0.22990, 1.08504),
  (-0.48656, -0.92531),
  (1.21020, 0.51383),
  (-1.21835, 0.60487),
  (0.66623, -1.25508),
  (0.52164, 1.62580),
  (-1.48966, -0.79971),
  (1.94532, -0.33318),
  (-1.22920, 1.88940),
  (-0.30413, -2.55934),
];

/// How many sigmas out the farthest tap of any frost in frost.glsl lies.
@internal
final double frostTapReach = [
  for (final (x, y) in [...frostEightTaps, ...frostSixteenTaps])
    sqrt(x * x + y * y),
].reduce(max);

/// How deep inside and how far outside its edge fake glass reads the
/// distance of a field body, in logical pixels: the range its 8-bit node
/// image holds, an eighth of a point a level. The bevel reaches about 22
/// points in and the contour a point or two out.
@internal
const double fakeFieldInside = 24;

/// See [fakeFieldInside].
@internal
const double fakeFieldOutside = 8;

/// How strong each light of a recipe's rim highlight is, its key and fill
/// amounts, the same on every glass: the line lights in proportion to its
/// mask (a strength of 1 would light all of it), and the diffuse glow,
/// `RimHighlightRecipe.diffuseAmount` of this, by the glow's own law.
@internal
const double rimLightAmount = 0.5;

/// The pairs of pixels along each side of a cell that copy_levels.frag has
/// room to average: a level's tent reaches [levelReach] of its strides
/// either side of the cell.
@internal
const int levelMostPairs = 64;

/// The coarsest blur level a copy carries: its cells average level 2 by
/// 32 pairs along each side.
@internal
const int levelMostDeep = 6;

/// The variance, in a copy's pixels squared, a bilinear read of a copy adds
/// to what it reads: the tent of one of its pixels.
@internal
const double bilinearTapVariance = 1 / 6;

/// The variance, in a copy's pixels squared, a copy pixel holds where it
/// averages more than one device pixel: a box one pixel wide.
@internal
const double copyPixelBoxVariance = 1 / 12;

/// The blur level of a copy's strip that the coarser levels and the fill
/// level average (copy_levels.frag's second pass); the first pass averages
/// the copy into the levels up to it.
@internal
const int coarseSourceLevel = 2;

/// The texels of the ring around each level of a copy's strip, which repeat
/// the level's edge so a bilinear read anywhere over the copy needs no clamp.
@internal
const int levelRing = 1;

/// How many of its strides the tent a level averages each cell by reaches
/// either side of the cell's middle, for the blur levels and the fill
/// levels alike. A read between cells is a tent of one stride, so a level's
/// kernel moves with what it averages only as far as the cell tent smooths
/// it. With a tent of one stride the blur under a sheet over text rows
/// moving by half points moved off its content by 8 channel levels at the
/// 99th percentile, in a grid of the level's cells; with two, by 3, and the
/// glass reads a level one finer for the same blur.
/// A fill under a scroll edge, 30 pt from a copy at half size, lies up to 6
/// levels of 128 off where a step crosses a cell with a tent of one stride,
/// against 1.5 with two.
@internal
const int levelReach = 2;

/// How many of its strides the tent of a blur level reaches where no glass
/// reads it, as level 2 of a strip that holds it only for its fill levels to
/// average: one. The fill level's tent, reaching [levelReach] of its own
/// strides, removes what the level aliases; its two strides took a tab bar
/// drag's first level pass from 0.52 to 0.91 million reads a frame and the
/// Pixel 6a's frame by about 1.1 ms, for nothing the glass shows.
@internal
const int unreadLevelReach = 1;

/// A level's variance past the copy pixel's box and its source's tent, in
/// units of this many to a copy pixel squared: a stride squared holds this
/// many of them, its tent reaching [levelReach] strides and a bilinear read
/// between cells. Blur level k up to [coarseSourceLevel] holds 4^k of them.
@internal
const double levelSpanScale =
    1 / ((levelReach * levelReach + 1) * bilinearTapVariance);

/// The variance of [coarseSourceLevel]'s own tent, in a copy's pixels
/// squared, which every level averaging it carries too.
@internal
const double levelSourceTent =
    (1 << 2 * coarseSourceLevel) *
    levelReach *
    levelReach *
    bilinearTapVariance;

/// [levelSourceTent] for a level 2 no glass reads, whose tent reaches
/// [unreadLevelReach] of its strides.
@internal
const double unreadSourceTent =
    (1 << 2 * coarseSourceLevel) *
    unreadLevelReach *
    unreadLevelReach *
    bilinearTapVariance;

/// [levelSourceTent] in [levelSpanScale]'s units.
@internal
const double levelSourceSpan = levelSourceTent * levelSpanScale;

/// The span ([levelSpanScale]) of the first level past [coarseSourceLevel]:
/// a span from it on reads that level or a coarser one.
@internal
const double levelSpanKnee =
    (1 << 2 * (coarseSourceLevel + 1)) + levelSourceSpan;

/// The ease a frost dissolves by from where it is gone (0) to where it is
/// whole (1), a smootherstep so neither end shows as a line: the
/// coefficients of t^3, t^4 and t^5.
@internal
const frostEase = (10.0, -15.0, 6.0);

/// The mask below which a band that fades out gives way to what lies under
/// it, all of it where the mask is gone, as iOS 27's soft scroll edge does
/// (measured on the simulator).
@internal
const double bandFadeMask = 0.03;

/// Rec.709's luminance weights, the material's luminance basis: a
/// color-card fit on the host's Metal shows less blue and cyan transfer error
/// with them than with Rec.601's.
@internal
const lumaWeights = (0.2126, 0.7152, 0.0722);

/// How much an iOS 27 face lifts the chroma of what it keeps of a colour
/// as it rolls the colour's luma off: `1 + faceChromaLift * (1 - kept)`.
@internal
const double faceChromaLift = 0.3;

/// The mirror that turns an edge's outward normal into the way glass parts
/// colors along, as the rows (x, y) and (y, z): the reflection across the
/// line 52.5 degrees from the right to the bottom, cos 105 and sin 105.
@internal
const partingMirror = (-0.258819, 0.965926, 0.258819);

/// The weights of the reads 1, 2 and 3 thirds of a parting's reach ahead
/// that red takes, and behind that blue takes: each weighted toward its far
/// end.
@internal
const partingSideWeights = (1 / 6, 1 / 3, 1 / 2);

/// The weights of the reads green takes, the point itself and 1 and 2
/// thirds of the parting's reach each way: each weighted toward the point.
@internal
const partingMiddleWeights = (1 / 3, 2 / 9, 1 / 9);

/// A lane of the floats a shader of the package reads, in an enum whose
/// order is the order Dart writes them in. The generated file of the enum
/// names each lane in the shader.
@internal
abstract interface class UniformLane implements Enum {
  /// How many floats the lane takes.
  int get width;
}

/// A lane the final shader may read through a global of its own.
@internal
abstract interface class GlobalLane implements UniformLane {
  /// Whether the shader copies the lane into a mediump global, which it can
  /// then change per fragment, rather than reading the uniform in place.
  bool get global;
}

/// Where [lane] starts among the floats of [lanes].
@internal
int laneOffset(List<UniformLane> lanes, UniformLane lane) {
  var offset = 0;
  for (var i = 0; i < lane.index; i++) {
    offset += lanes[i].width;
  }
  return offset;
}

/// The floats [lanes] take in whole vec4s.
@internal
int laneBlockFloats(List<UniformLane> lanes) =>
    (laneOffset(lanes, lanes.last) + lanes.last.width + 3) ~/ 4 * 4;

/// The floats of every lane of [lanes] from [values], which names each lane
/// once, in whole vec4s: what a shader reads of the block.
@internal
List<double> laneBlock<L extends UniformLane>(
  List<L> lanes,
  Map<L, List<double>> values,
) {
  assert(values.length == lanes.length, 'every lane of the block, once');
  final block = List<double>.filled(laneBlockFloats(lanes), 0);
  var offset = 0;
  for (final lane in lanes) {
    final floats = values[lane]!;
    assert(floats.length == lane.width, '$lane takes ${lane.width} floats');
    block.setRange(offset, offset += lane.width, floats);
  }
  return List.unmodifiable(block);
}

/// The floats fake_glass_surface.frag reads after its size.
@internal
enum FakeSurfaceLane implements UniformLane {
  shapeType,
  cornerRadius,
  tint(4),
  glintStrength,
  contourStrength,
  contourWidth,
  contourDirectionality,
  bevelShadowStrength,

  /// The logical size of one device pixel.
  pixelSize,

  /// 1 draws only the band outside the shape (FakeSurfacePass.outerBand).
  outerBandOnly,

  /// The premultiplied emission of the face the backdrop filter produced.
  faceEmission(3),

  /// 1 draws only the light on the rim, added over the body
  /// (FakeSurfacePass.light).
  lightOnly,

  /// A pair's bottom corner radius, or -1 for one radius.
  bottomRadius,

  /// The opacity of an iOS 27 recipe's rim highlight, which the light pass
  /// draws where direct glass draws its glint; 0 for other glass.
  highlightOpacity,
  highlightWidth,
  highlightDiffuseWidth,

  /// The cosines of the half angles the highlight's line and its diffuse
  /// glow light.
  highlightSpread(2),
  highlightDiffuseBias,
  highlightCurvature,

  /// The light the highlight adds where it is full.
  highlightLift,

  /// The opacity of an iOS 27 recipe's ring shadow, which takes the bevel
  /// shadow's place; 0 for other glass.
  ringOpacity,
  ringOffset,
  ringStroke,
  ringInverseRadius,

  /// How dark an iOS 27 recipe's dark specular makes its band where it is
  /// full, which takes the contour's place; 0 for other glass.
  specularStrength,
  specularWidth,

  /// The cosine of the half angle the dark specular darkens.
  specularSpread,

  /// The bias the dark specular's mask takes, from its amount.
  specularBias,

  /// How far inside the edge an iOS 27 recipe's dark specular starts.
  specularInset;

  const FakeSurfaceLane([this.width = 1]);

  @override
  final int width;
}

/// The floats bent_content.frag reads.
@internal
enum BentContentLane implements UniformLane {
  size(2),
  radius,

  /// 0 draws what the content takes of what lies under it, 1 the content.
  pass,

  /// Where the picture of the content starts in the shape's coordinates.
  pictureOrigin(2),

  /// One over the picture's size.
  pictureScale(2),

  /// The amount and depth of the first bend, then of the second.
  bends(4),

  /// How far the colors part and how deep from the rim the parting fades.
  parting(2),

  /// Logical pixels per device pixel.
  pixel;

  const BentContentLane([this.width = 1]);

  @override
  final int width;
}

/// The way light travels across glass, in layer space: down the screen.
@internal
const lightDirection = (0.0, 1.0);

/// The floats of the final shader's uFace: the glass's look under its
/// settings, the same for every draw of it.
@internal
enum FaceLane implements GlobalLane {
  /// The tint, at 8 bits a channel.
  tint(4),

  /// How far the bevel shifts what it reads at most, in device pixels of the
  /// matte, as every length of the geometry: the drawn refraction amount.
  /// The shader turns the shift into the fragments of the draw.
  refractionAmount,
  dispersion,

  glintStrength,

  /// One less the backdrop's shrink.
  backdropScale,
  saturation,

  /// The direct model's contour's strength.
  contourStrength.inPlace(),

  /// How deep inside the edge the rim lighting and contour reach, in device
  /// pixels (`rimReach`).
  rimReach,

  /// The glint line's width, in device pixels.
  glintWidth,

  /// The contour's width, in device pixels.
  contourWidth,
  contourDirectionality,
  vibrancy,
  bevelShadowStrength,

  /// How deep the bevel shadow fades inward, in device pixels.
  bevelShadowDepth,

  /// How far the bevel shadow lies along the light, in device pixels.
  bevelShadowOffset,

  /// Which slot of uRecipes the glass's recipe fills, 0 for the direct model.
  colorModelCode.inPlace(),

  /// How much of the glass is drawn, from 0 to 1.
  visibility.inPlace(),

  /// 1 lets the material's alpha fade the frost away with the rest of the
  /// material; 0 keeps unfrosted glass opaque and fades the material to the
  /// refracted backdrop instead, so visibility 0 shows the backdrop as it is.
  blurFade,
  transmissionGamma,

  /// How deep the final shader reads the geometry, in device pixels
  /// (`readDepth`).
  readDepth,

  /// How far outside the edge the glass's recipes draw, their dark specular
  /// bands, in device pixels (`recipeEdges`' outward reach).
  outsideReach;

  const FaceLane([this.width = 1]) : global = width == 1;

  const FaceLane.inPlace() : width = 1, global = false;

  @override
  final int width;

  /// Every float but the [FaceLane.inPlace] ones: a variant with looks
  /// changes some per fragment, and the Mali register counts were reviewed
  /// with the rest read that way.
  @override
  final bool global;
}

/// The floats of the final shader's uAtlasPlace: where a drawn atlas lies in
/// the texture it shares with the other atlases of its frame.
@internal
enum AtlasPlaceLane implements UniformLane {
  /// The texel of the first entry of its table.
  tableOrigin,

  /// The texture's size, in texels.
  textureSize;

  @override
  int get width => 2;
}

/// The floats of the final shader's uGeometry: where the glass's geometry lies
/// and what its settings give the bevel, in device pixels of the matte.
@internal
enum GeometryLane implements GlobalLane {
  /// Where the geometry buffer's top-left lies.
  geometryOffset(2),

  /// The geometry buffer's size, one texel a pixel.
  geometrySize(2),

  /// The material's center.
  materialCenter(2),

  /// How far in the refraction reaches.
  refractionHeight,

  /// 1 where refraction fits the shape.
  refractionFits;

  const GeometryLane([this.width = 1]);

  @override
  final int width;

  /// Every float: read in place from the highp block, its arithmetic would
  /// turn highp.
  @override
  bool get global => width == 1;
}

/// The floats of the final shader's uMapping, from fragment coordinates to
/// the matte and the backdrop the glass reads, in device pixels.
@internal
enum MappingLane implements UniformLane {
  /// The basis from fragment coordinates into the matte: x.x, y.x, x.y,
  /// y.y.
  filterToMatteBasis(4),

  /// The rect of the matte (left, top, right, bottom) the filter took the
  /// backdrop for. Outside it the filter's input is transparent or clamped,
  /// so displaced reads are mirrored back in at its edge.
  backdropBounds(4),

  /// Where fragment zero lies in the matte.
  filterToMatteOffset(2),

  /// Where fragment coordinates start on the screen: zero for a filter,
  /// whose coordinates are its input's; the origin of the copy a paint
  /// samples.
  backdropOrigin(2);

  const MappingLane(this.width);

  @override
  final int width;
}

/// How many iOS 27 recipes one layer's glass shades besides the direct
/// model, each in a slot of uRecipes; more fold onto the first.
@internal
const int colorModelSlotCount = 3;

/// The floats of one slot of the final shader's uRecipes: a `GlassRecipe`
/// as the shader takes it, its widths in device pixels.
@internal
enum RecipeLane implements UniformLane {
  /// The face's black, white and saturation.
  face(3),

  /// How far the face rolls off toward its brightest luma: one less that
  /// luma, 0 rolling nothing off.
  faceRollOff,

  /// The colour over the face, premultiplied.
  faceFill(4),

  /// The bleed's black, white and saturation.
  bleed(3),

  /// The bleed's opacity, negative where it takes the bright parts.
  bleedOpacity,

  /// What a tint channel becomes where the face is black and where it is
  /// white: the scale and bias of each over the tint's channel.
  tintRamp(4),

  /// The rim highlight's brightening: black, white and saturation.
  brighten(3),
  highlightOpacity,
  highlightWidth,
  highlightDiffuseWidth,
  highlightCurvature,

  /// Whether a tint follows the face's luma (1) or each channel (0).
  tintLumaWeight,

  /// The cosines of the half angles the highlight's line and its diffuse
  /// glow light.
  highlightSpread(2),

  /// The bias the diffuse glow's mask takes, from its amount.
  highlightDiffuseBias,

  /// The least a tint channel becomes where the face is black.
  tintFloor,

  /// The bias the dark specular's mask takes, from its amount.
  specularBias,
  specularWidth,
  specularColorBias,

  /// The cosine of the half angle the dark specular darkens.
  specularSpread,
  ringOpacity,
  ringOffset,
  ringStroke,

  /// One over the ring shadow's blur radius.
  ringInverseRadius,

  /// How far inside the edge the dark specular's band starts: 0 for a band
  /// wholly outside the glass, a lifted lens's starts inside it.
  specularInset;

  const RecipeLane([this.width = 1]);

  @override
  final int width;
}

/// The floats of one look of a buffer's shapes, which the atlas pass reads
/// as two vec4s, the tint and the response (gpu/looks.glsl).
@internal
enum LookLane implements UniformLane {
  /// The tint, straight.
  tint(4),
  saturation,
  transmissionGamma,
  vibrancy,

  /// The visibility, from 0 to 1, plus [lookModelStride] times the color
  /// model's code (0 direct, 1 to [colorModelSlotCount] a slot).
  visibilityAndModel;

  const LookLane([this.width = 1]);

  @override
  final int width;
}

/// What a step of the color model's code adds to a look's
/// [LookLane.visibilityAndModel]: more than any visibility.
@internal
const double lookModelStride = 2;

/// A look's [LookLane.visibilityAndModel] of [visibility] and color model
/// [code].
@internal
double lookVisibilityAndModel(double visibility, double code) =>
    visibility + code * lookModelStride;

/// The floats of the final shader's uEffects, the inputs of its optional
/// effects, in one declaration: a Metal stage has 31 buffer slots, and a
/// shader past them fails to compile on Metal alone (Vulkan and GLES accept
/// it).
@internal
enum EffectsLane implements UniformLane {
  /// The opaque color the glass is shaded over when it is drawn as a paint
  /// instead of a backdrop filter: every backdrop read returns it. Alpha 0
  /// reads the backdrop.
  solidBackdrop(4),

  /// How far outside itself the glass reads the backdrop at its edge and how
  /// deep from the edge that reaches, both in matte device pixels (zero pulls
  /// nothing); half the center line the pull and the aberration point away
  /// from, positive along x and negative along y; half the short side of the
  /// material.
  backdropPull(4),

  /// How far apart the outermost of the seven reads that part the colors
  /// lie, and how deep from the edge the parting fades to nothing, both in
  /// matte device pixels; zero parts nothing.
  backdropAberration(2),

  /// Above zero when the copy the glass samples has fewer pixels than the
  /// screen, so no glass reads its own texel; at 1 or more, the copy fills
  /// the top-left 1 / reduced of its texture along each side (a layer whose
  /// copy is drawn in its corner).
  backdropReduced,

  /// How many of the slots of uGlows the draw lights, in order.
  glowCount;

  const EffectsLane([this.width = 1]);

  @override
  final int width;
}

/// How many lit shapes the final shader variants that read an atlas light
/// in one draw, each in a slot of uGlows; a read that several glass share
/// lights at most this many.
@internal
const int glowSlotCount = 4;

/// The floats of one slot of the final shader's uGlows: the touch glow of
/// one lit shape (glass_glow.glsl), in the draw's matte device pixels.
@internal
enum GlowLane implements UniformLane {
  /// The spot's center, its falloff `log2(e) / (2 sigma^2)` per squared
  /// device pixel, and its gain.
  spot(4),

  /// The box of the shape the glow lights: its center and half size.
  fence(4),

  /// The wash, faded by the shape's visibility.
  wash,

  /// The shape's visibility, which fades the spot's dodge.
  visibility,

  /// The radii of the fence's corners along x and y, which round the box to
  /// the shape's outline: other glass in the box's corners stays unlit.
  corners(2);

  const GlowLane([this.width = 1]);

  @override
  final int width;
}

/// The floats of the final shader's uCopy: the levels a copy carries beside
/// it (copy_levels.glsl), and how the glass blurs it by depth and mixes its
/// fill. All zero where the glass reads no copy.
@internal
enum CopyLane implements UniformLane {
  /// The texels of the texture the copy lies in to a pixel of the final
  /// shader's uSize: 1 where the shader filters the layer the copy lies in,
  /// whose texture Impeller may round a row short of the one laid out under
  /// a transform off whole pixels, and one over the share where it reads an
  /// image.
  levelTexels,

  /// The copy's top left on the screen's grid of copy pixels.
  levelGrid(2),

  /// Where the copy's top left lies in the texture, in texels.
  levelCopyAt(2),

  /// The texel row the levels' cells start at.
  levelRow,

  /// The texel column the finest blur level's cells start at.
  levelBlurAt,

  /// The copy's width rounded up to whole cells of the coarsest blur level.
  levelWidth,

  /// Device pixels a copy pixel holds along each side.
  levelShare,

  /// The finest and the coarsest blur level, 0 for none.
  levelFinest,
  levelCoarsest,

  /// The blur's sigma, in device pixels, at the ramp's four stops from the
  /// deepest.
  blurSigmas(4),

  /// The depths, in the geometry's pixels, of the ramp's stops after the
  /// deepest, which lies at the middle of each shape.
  blurDepths(3),

  /// One over the fill level's stride, 0 for no fill.
  fillInverseStride,

  /// How far a channel moves to the fill where the fill is lighter and where
  /// it is darker, and how much of the result the fill covers.
  fillMix(3),

  /// Where the copy's uv lands in the fill level, in texels, over the uv
  /// scaled by [fillInverseStride].
  fillOffset(2);

  const CopyLane([this.width = 1]);

  @override
  final int width;
}

/// The floats of the final shader's uBand, the scroll edge the band variant
/// draws beside the glass, in fragment coordinates.
@internal
enum BandLane implements UniformLane {
  /// The band's rect.
  rect(4),

  /// The sigma, in device pixels, of the band's blur where its mask is
  /// whole.
  sigma,

  /// The fragment row where the fade and the mask are whole.
  fadeWhole,

  /// The fragment row where the fade and the mask are down to their
  /// floors.
  fadeGone,

  /// How much lighter the color is drawn.
  lighten,

  /// The fade, premultiplied. It lies over what the glass reads too.
  fade(4),

  /// The fragment rows the hairline spans.
  hairlineRows(2),
  hairlineAlpha,

  /// How much of the band is shown.
  presence,
  saturation,
  hairlineColor(3),

  /// What the mask, and the fade, fall to past the row where they dissolve:
  /// a hard band's mask keeps a floor and its fade stays whole.
  frostFloor,
  fadeFloor,

  /// The share of [sigma] the blur keeps where the mask is at 0, 0.25, 0.5
  /// and 0.75.
  taper(4),

  /// 1 where the band gives way to what lies under it as its mask goes, as
  /// a soft band does; 0 where it covers it to its edge.
  fadesOut,

  /// How the band mixes its fill in: how far a channel moves toward the
  /// fill where it is lighter and where it is darker, how much of the result
  /// it covers, and 1 where all three fall with the mask, as a soft band's
  /// do, 0 where they hold.
  fill(4),

  /// Where the band reads its fill from the levels beside the copy
  /// (`bandFillLanes`): the inverse of the level's stride, 0 for none, and
  /// the offset to its cells.
  fillAt(3);

  const BandLane([this.width = 1]);

  @override
  final int width;
}

/// The floats of `backdrop_band.frag`'s uBandFrost: a scroll edge's frost
/// drawn from a copy and the levels beside it, in fragment coordinates.
@internal
enum BandFrostLane implements UniformLane {
  /// The color matrix's 4 x 4 part, a column each: what the red, green,
  /// blue and alpha it reads add to each channel it draws.
  fromRed(4),
  fromGreen(4),
  fromBlue(4),
  fromAlpha(4),

  /// The color matrix's offset, as a share of full intensity.
  offset(4),

  /// The copy in the texture, in its pixels, half a pixel in from its edge.
  bounds(4),

  /// The fragments the frost covers: each pixel is covered as much as it
  /// lies inside.
  shown(4),

  /// The share of [sigma] the blur keeps where the mask is at 0, 0.25, 0.5
  /// and 0.75.
  taper(4),

  /// The fragment rows where the mask is whole and where it is down to its
  /// floor, and the floor.
  rows(3),

  /// 1 where the frost gives way to what lies under it as its mask goes, as
  /// a soft band's does; 0 where it covers it to its edge.
  fadesOut,

  /// The copy's pixels per fragment.
  scale,

  /// The sigma, in the copy's pixels, of the blur where the mask is whole.
  sigma,

  /// How the frost mixes its fill in, as [BandLane.fill].
  fill(4),

  /// Where the frost reads its fill, as [BandLane.fillAt].
  fillAt(3);

  const BandFrostLane([this.width = 1]);

  @override
  final int width;
}

String _screaming(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]}').toUpperCase();

String _float(double value) {
  final text = value.toString();
  return text.contains('.') || text.contains('e') ? text : '$text.0';
}

String _taps(List<(double, double)> taps) => [
  for (final (x, y) in taps) 'TAP(${_float(x)}, ${_float(y)})',
].join(' ');

String _vec3((double, double, double) value) =>
    'vec3(${_float(value.$1)}, ${_float(value.$2)}, ${_float(value.$3)})';

String _laneValue(String Function(int) vec4, int offset, int width) {
  String float(int at) => '${vec4(at ~/ 4)}.${'xyzw'[at % 4]}';
  if (width == 1) return float(offset);
  final last = offset + width - 1;
  if (width == 4 && offset % 4 == 0) return vec4(offset ~/ 4);
  if (offset ~/ 4 == last ~/ 4) {
    return '${vec4(offset ~/ 4)}.'
        '${'xyzw'.substring(offset % 4, last % 4 + 1)}';
  }
  return 'vec$width('
      '${[for (var i = offset; i <= last; i++) float(i)].join(', ')})';
}

String _laneName(String prefix, UniformLane lane) =>
    '$prefix${lane.name[0].toUpperCase()}${lane.name.substring(1)}';

String _slotLanes(
  String block,
  List<UniformLane> lanes, {
  required String slots,
  required String prefix,
  bool highp = false,
}) {
  final vec4s = laneBlockFloats(lanes) ~/ 4;
  String vec4(int i) => '$block[(slot) * $vec4s${i == 0 ? '' : ' + $i'}]';
  String define(UniformLane lane) =>
      '#define ${_laneName(prefix, lane)}(slot) '
      '${_laneValue(vec4, laneOffset(lanes, lane), lane.width)}';
  return [
    'uniform ${highp ? 'highp ' : ''}vec4 $block[$slots * $vec4s];',
    for (final lane in lanes) define(lane),
  ].join('\n');
}

String _lanes(
  String block,
  List<UniformLane> lanes, {
  bool highp = false,
  String prefix = 'u',
}) {
  final vec4s = laneBlockFloats(lanes) ~/ 4;
  String vec4(int i) => vec4s == 1 ? block : '$block[$i]';
  final count = vec4s == 1 ? '' : '[$vec4s]';
  return [
    'uniform ${highp ? 'highp ' : ''}vec4 $block$count;',
    for (final lane in lanes)
      () {
        final value = _laneValue(vec4, laneOffset(lanes, lane), lane.width);
        final name = _laneName(prefix, lane);
        if (lane case GlobalLane(global: true)) {
          assert(lane.width == 1, 'a global lane is one float');
          return 'float $name = $value;';
        }
        return '#define $name $value';
      }(),
  ].join('\n');
}

String _rows(String prefix, List<Enum> lanes, List<String> vec4s) => [
  '#define ${prefix}_ROW_VEC4S ${lanes.length ~/ 4}',
  for (var i = 0; i < vec4s.length; i++) '#define ${prefix}_${vec4s[i]} $i',
].join('\n');

String _guarded(String name, String body) {
  final guard = _screaming(name.replaceAll('.', '_'));
  return '''
// Generated from lib/src/painting/shader_constants.dart by
// test/shader_constants_test.dart: do not edit.

#ifndef $guard
#define $guard

$body

#endif
''';
}

// The weights a color model's code gives the direct model and each slot:
// 1 for its own, 0 for the others.
final String _colorModelWeights = () {
  assert(colorModelSlotCount == 3, 'The weights are a vec4.');
  final codes = [
    for (var code = 0; code <= colorModelSlotCount; code++)
      _float(code.toDouble()),
  ];
  return '''
vec4 colorModelWeightsOf(float code) {
    return vec4(equal(vec4(code), vec4(${codes.join(', ')})));
}''';
}();

/// The GLSL files written from this table, by name in lib/assets/shaders.
@internal
final Map<String, String> generatedShaderFiles = {
  'shader_constants.glsl': _guarded(
    'shader_constants.glsl',
    '''
#define GEOMETRY_MAX_SHAPES $geometryMaxShapesPerDraw
#define SHAPE_INDEX_MASK ${geometryMaxShapesPerDraw - 1}
const float kFarOutside = ${_float(kFarOutside)};
${[for (final type in RawShapeType.values) '#define ${type._macro} ${_float(type.shaderIndex)}'].join('\n')}

#define ATLAS_TILE_SIZE ${_float(atlasTileSize.toDouble())}
#define RAMP_FILL ${_float(AtlasRamp.fill)}
#define RAMP_RUN ${_float(AtlasRamp.run)}
#define MEMBER_STARTS_GROUP ${_float(AtlasRamp.startsGroup)}
#define MEMBER_NONE ${_float(AtlasRamp.none)}

${_rows('SHAPE', ShapeLane.values, ['PRIMITIVE', 'INVERSE_BASIS', 'PLACEMENT'])}
${_rows('SQUIRCLE', SquircleLane.values, ['DEGREES_AND_SPANS', 'CIRCLE_CENTERS', 'AXES_AND_RADII'])}
const float kOpticalCornerRadiusScale = ${_float(opticalCornerRadiusScale)};
const float kRimLineBias = ${_float(1 / rimLightAmount - 2)};
const float kSmoothUnionDepth = ${_float(smoothUnionDepth)};

const float kGlintBleed = ${_float(GlassGlint.bleed)};
const float kGlintBleedReach = ${_float(GlassGlint.bleedReach)};
const float kGlintPeak = ${_float(GlassGlint.peak)};
const float kGlintLuminance = ${_float(GlassGlint.directLuminance)};
const float kGlintVibrancy = ${_float(GlassGlint.directVibrancy)};
const float kFittedBevel = ${_float(GlassShift.fittedBevel)};
const float kFittedShift = ${_float(GlassShift.fittedShift)};
const float kClearBevel = ${_float(GlassShift.clearBevel)};
const float kClearShift = ${_float(GlassShift.clearShift)};
const float kDispersionSpread = ${_float(GlassShift.dispersionSpread)};
const float kFrostEightMost = ${_float(frostEightMost)};
#define LATTICE_MOST_PAIRS $latticeMostPairs
#define LATTICE_SQUARE_PAIRS $latticeSquarePairs
#define FROST_EIGHT_TAPS(TAP) ${_taps(frostEightTaps)}
#define FROST_SIXTEEN_TAPS(TAP) ${_taps(frostSixteenTaps)}
const float kFakeFieldInside = ${_float(fakeFieldInside)};
const float kFakeFieldOutside = ${_float(fakeFieldOutside)};
#define LEVEL_MOST_PAIRS $levelMostPairs
#define LEVEL_MOST_DEEP $levelMostDeep
const float kBilinearTapVariance = ${_float(bilinearTapVariance)};
const float kCopyPixelBoxVariance = ${_float(copyPixelBoxVariance)};
const float kCoarseSourceLevel = ${_float(coarseSourceLevel.toDouble())};
const float kLevelRing = ${_float(levelRing.toDouble())};
const float kLevelSpanScale = ${_float(levelSpanScale)};
const float kLevelReach = ${_float(levelReach.toDouble())};
const float kLevelSourceTent = ${_float(levelSourceTent)};
const float kLevelSourceSpan = ${_float(levelSourceSpan)};
const float kLevelSpanKnee = ${_float(levelSpanKnee)};
const vec3 kFrostEase = ${_vec3(frostEase)};
const float kBandFadeMask = ${_float(bandFadeMask)};
const vec3 LUMA_WEIGHTS = ${_vec3(lumaWeights)};
const float kFaceChromaLift = ${_float(faceChromaLift)};
const vec3 kPartingMirror = ${_vec3(partingMirror)};
const vec3 kPartingSide = ${_vec3(partingSideWeights)};
const vec3 kPartingMiddle = ${_vec3(partingMiddleWeights)};
#define COLOR_MODEL_SLOTS $colorModelSlotCount
$_colorModelWeights
const float kLookModelStride = ${_float(lookModelStride)};
const vec2 kLightDirection = vec2(${_float(lightDirection.$1)}, ${_float(lightDirection.$2)});
const float kGlintWidth = ${_float(GlassRim.glintWidth)};
const float kGlintWrap = ${_float(GlassRim.glintWrap)};
const float kGlintOppositeStrength = ${_float(GlassRim.glintOppositeStrength)};
const float kBevelShadowDepth = ${_float(GlassRim.bevelShadowDepth)};
const float kBevelShadowOffset = ${_float(GlassRim.bevelShadowOffset)};
const float kBevelShadowDirectionality = ${_float(GlassRim.bevelShadowDirectionality)};
const float kLeastBevelShadowStrength = ${_float(GlassRim.leastBevelShadowStrength)};''',
  ),
  'fake_glass_lanes.glsl': _guarded(
    'fake_glass_lanes.glsl',
    _lanes('uFake', FakeSurfaceLane.values),
  ),
  'bent_content_lanes.glsl': _guarded(
    'bent_content_lanes.glsl',
    _lanes('uBent', BentContentLane.values),
  ),
  'copy_lanes.glsl': _guarded(
    'copy_lanes.glsl',
    _lanes('uCopy', CopyLane.values, highp: true),
  ),
  'band_frost_lanes.glsl': _guarded(
    'band_frost_lanes.glsl',
    _lanes('uBandFrost', BandFrostLane.values, highp: true),
  ),
  'final_lanes.glsl': _guarded('final_lanes.glsl', '''
${_lanes('uGeometry', GeometryLane.values, highp: true)}

${_lanes('uFace', FaceLane.values)}

${_lanes('uMapping', MappingLane.values, highp: true)}

${_slotLanes('uRecipes', RecipeLane.values, slots: 'COLOR_MODEL_SLOTS', prefix: 'recipe')}

${_lanes('uEffects', EffectsLane.values, highp: true)}

#if GLOW_SLOTS > 0
${_slotLanes('uGlows', GlowLane.values, slots: 'GLOW_SLOTS', prefix: 'glow', highp: true)}
#endif

#include "copy_lanes.glsl"

#if FROST_BAND
${_lanes('uBand', BandLane.values, highp: true, prefix: 'uBand')}
#endif

#if !COMPUTED_SHAPE
${_lanes('uAtlasPlace', AtlasPlaceLane.values, highp: true, prefix: 'uAtlas')}
#endif'''),
};
