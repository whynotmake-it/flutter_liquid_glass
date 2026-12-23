import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/atlas_lease.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_filter.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_uniforms.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';

/// One draw of the final glass shader: every uniform and sampler it reads,
/// in sections that each own their uniforms.
///
/// [GlassShading] writes all of a draw before it makes a filter or paint of
/// it, so no draw depends on what another left in the shader.
@internal
@immutable
final class GlassDraw {
  /// Creates the draw, with a [band] exactly when its [variant] draws one.
  GlassDraw({
    required this.variant,
    required this.face,
    required this.geometry,
    required this.mapping,
    this.reading = const BackdropReading(),
    this.band,
    this.glows = DrawnGlows.none,
  }) : assert(
         (band != null) == FinalShaderVariant.all[variant].band,
         'A band variant draws a band, and no other variant does.',
       ),
       assert(
         glows.count <= FinalShaderVariant.all[variant].glowSlots,
         'A draw lights no more glows than its variant has slots for.',
       );

  /// The index in [FinalShaderVariant.all] of the shader it draws with.
  final int variant;

  /// The material: settings, appearance and color models.
  final GlassFace face;

  /// Where the shader reads its shapes.
  final GeometryBinding geometry;

  /// From fragment coordinates into the matte.
  final MatteMapping mapping;

  /// What the shader reads under the glass.
  final GlassReading reading;

  /// The scroll edge the band variant draws beside the glass.
  final BandUniforms? band;

  /// The touch glows it lights.
  final DrawnGlows glows;

  /// This draw with the parts given changed.
  GlassDraw copyWith({MatteMapping? mapping, GlassReading? reading}) =>
      GlassDraw(
        variant: variant,
        face: face,
        geometry: geometry,
        mapping: mapping ?? this.mapping,
        reading: reading ?? this.reading,
        band: band,
        glows: glows,
      );

  @override
  bool operator ==(Object other) =>
      other is GlassDraw &&
      other.variant == variant &&
      other.face == face &&
      other.geometry == geometry &&
      other.mapping == mapping &&
      other.reading == reading &&
      other.band == band &&
      other.glows == glows;

  @override
  int get hashCode => Object.hash(variant, geometry, mapping, reading);
}

/// The final shader's floats one layout of the glass's material sets.
@internal
@immutable
final class GlassFace {
  const GlassFace._({required this.face, required this.colorModels});

  /// The material of [appearance] under [settings], its color model in one
  /// of the slots [colorModels] fill, its direct model's rim lit by [rim],
  /// reaching as far as that rim and the [edges] of the recipes it draws
  /// ([recipeEdges]).
  ///
  /// Colors go in at 8 bits a channel. The shader fades the whole material
  /// with visibility, so the color factors go in at full strength. Frosted
  /// glass cross-fades its blur away ([blurs]), unfrosted glass stays alpha 1
  /// and cross-fades its material in the shader, so both match the backdrop
  /// at visibility 0.
  factory GlassFace.of({
    required GlassOptics settings,
    required WornAppearance appearance,
    required List<WornLook> colorModels,
    required double devicePixelRatio,
    required bool blurs,
    DirectRim rim = DirectRim.none,
    ({double inward, double outward}) edges = (inward: 0, outward: 0),
  }) {
    final dpr = devicePixelRatio;
    final tint = appearance.tint;
    final model = appearance.colorModel;
    final contour = (rim.contourStrength.clamp(0.0, 1.0) * 255).round();
    return GlassFace._(
      face: laneBlock(FaceLane.values, {
        FaceLane.tint: [
          _channel(tint.r),
          _channel(tint.g),
          _channel(tint.b),
          _channel(tint.a),
        ],
        FaceLane.refractionAmount: [settings.drawnRefractionAmount * dpr],
        FaceLane.dispersion: [settings.lens.dispersion],
        FaceLane.glintStrength: [rim.glintStrength],
        FaceLane.backdropScale: [1 - settings.lens.drawnShrink],
        FaceLane.saturation: [model.transfer.saturation],
        FaceLane.contourStrength: [contour / 255],
        FaceLane.rimReach: [
          rimReach(rim, devicePixelRatio: dpr, recipeReach: edges.inward),
        ],
        FaceLane.glintWidth: [GlassRim.glintWidth * dpr],
        FaceLane.contourWidth: [rim.contourWidth * dpr],
        FaceLane.contourDirectionality: [rim.contourDirectionality],
        FaceLane.vibrancy: [model.transfer.vibrancy],
        FaceLane.bevelShadowStrength: [rim.bevelShadowStrength],
        FaceLane.bevelShadowDepth: [GlassRim.bevelShadowDepth * dpr],
        FaceLane.bevelShadowOffset: [GlassRim.bevelShadowOffset * dpr],
        FaceLane.colorModelCode: [colorModelCode(model, colorModels)],
        FaceLane.visibility: [appearance.visibility],
        FaceLane.blurFade: [if (blurs) 1 else 0],
        FaceLane.transmissionGamma: [model.transfer.transmissionGamma],
        FaceLane.readDepth: [
          readDepth(
            settings,
            rim: rim,
            devicePixelRatio: dpr,
            recipeReach: edges.inward,
          ),
        ],
        FaceLane.outsideReach: [edges.outward * dpr],
      }),
      colorModels: List.unmodifiable(<double>[
        for (var i = 0; i < colorModelSlotCount; i++)
          ...i < colorModels.length
              ? recipeLanes(
                  colorModels[i],
                  system: settings.drawnSystem,
                  devicePixelRatio: dpr,
                )
              : _noModel,
      ]),
    );
  }

  static double _channel(double value) =>
      (value * 255).round().clamp(0, 255) / 255;

  // A slot no shape reads.
  static final _noModel = List<double>.filled(
    laneBlockFloats(RecipeLane.values),
    0,
  );

  static final _refractionAmountAt = laneOffset(
    FaceLane.values,
    FaceLane.refractionAmount,
  );

  static final _blurFadeAt = laneOffset(FaceLane.values, FaceLane.blurFade);

  /// uFace, by [FaceLane].
  final List<double> face;

  /// uRecipes: three slots of iOS 27 recipes.
  final List<double> colorModels;

  /// 1 where the frost fades out with visibility.
  double get blurFade => face[_blurFadeAt];

  /// This face over a copy it blurs or fills from the copy's levels. The
  /// blur and the fill are drawn at full strength whatever the glass's
  /// visibility, so such glass fades by its alpha as frosted glass does, and
  /// not to the blurred copy.
  GlassFace get fadedByAlpha => blurFade == 1
      ? this
      : GlassFace._(
          face: List.unmodifiable(<double>[...face]..[_blurFadeAt] = 1),
          colorModels: colorModels,
        );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassFace &&
          listEquals(other.face, face) &&
          listEquals(other.colorModels, colorModels);

  @override
  int get hashCode => Object.hash(face[0], face[_refractionAmountAt], blurFade);
}

/// How deep inside the edge of glass its [rim] lighting and contour reach,
/// in device pixels: the glint's bleed, the contour's half pixel and the
/// bevel shadow's strip, each only where it draws, and the edges of its
/// recipes, [recipeReach] logical pixels deep.
@internal
double rimReach(
  DirectRim rim, {
  required double devicePixelRatio,
  double recipeReach = 0,
}) {
  final dpr = devicePixelRatio;
  var reach = 0.0;
  if (rim.glintStrength > 0) {
    reach = max(reach, GlassRim.glintWidth * dpr * GlassGlint.bleedReach);
  }
  if (rim.contourWidth > 0) {
    reach = max(reach, 0.5);
  }
  if (rim.drawsBevelShadow) {
    reach = max(
      reach,
      _saturatingSmoothstep(
        (GlassRim.bevelShadowDepth + GlassRim.bevelShadowOffset) * dpr,
      ),
    );
  }
  return max(reach, recipeReach * dpr);
}

/// How deep into glass drawn with [settings] and [rim] the final shader
/// reads its geometry, in device pixels: a pixel past the bevel and the
/// rim, deeper than which only coverage reads the distance.
@internal
double readDepth(
  GlassOptics settings, {
  required DirectRim rim,
  required double devicePixelRatio,
  double recipeReach = 0,
}) =>
    max(
      settings.drawnRefractionHeight * devicePixelRatio,
      rimReach(
        rim,
        devicePixelRatio: devicePixelRatio,
        recipeReach: recipeReach,
      ),
    ) +
    1;

/// All a change of settings, rim or recipes asks of the geometry of glass
/// drawn with them at a [devicePixelRatio]: how deep into the glass the
/// final shader reads it ([inward]), whether it reads how deep every pixel
/// lies past that ([interior]), how far its contour or dark specular
/// reaches out ([contourOutset]) and whether its shapes lean ([leans]).
@internal
@immutable
final class GeometryNeed {
  /// The need of glass drawn with [settings], [rim] and recipes whose
  /// [edges] reach as far as [recipeEdges] gives, at [devicePixelRatio],
  /// reading the depth of its [interior] where it blurs by depth.
  factory GeometryNeed.of(
    GlassOptics settings, {
    required double devicePixelRatio,
    DirectRim rim = DirectRim.none,
    ({double inward, double outward}) edges = (inward: 0, outward: 0),
    bool interior = false,
  }) {
    final dpr = devicePixelRatio;
    final exactInward = readDepth(
      settings,
      rim: rim,
      devicePixelRatio: dpr,
      recipeReach: edges.inward,
    );
    var inward = 1.0;
    while (inward < exactInward) {
      inward *= _inwardBucketGrowth;
    }
    final outset = max(rim.contourWidth, edges.outward);
    return GeometryNeed._(
      devicePixelRatio: dpr,
      inward: inward,
      exactInward: exactInward,
      contourOutset: outset <= 0 ? 0 : max(0.5 / dpr, outset + 1 / dpr),
      leans: settings.refractionFitsShape,
      interior: interior,
    );
  }

  const GeometryNeed._({
    required this.devicePixelRatio,
    required this.inward,
    required this.exactInward,
    required this.contourOutset,
    required this.leans,
    required this.interior,
  });

  /// The device pixel ratio the geometry is encoded at.
  final double devicePixelRatio;

  /// How deep into the glass its geometry is encoded, in device pixels.
  final double inward;

  /// [inward] before it was bucketed.
  final double exactInward;

  /// How far a contour reaches out of a shape, in logical pixels.
  final double contourOutset;

  /// Whether the shapes are encoded leaning
  /// ([GlassOptics.refractionFitsShape]).
  final bool leans;

  /// Whether the final shader reads how deep each pixel lies however far
  /// past [inward]: a blur of a copy ramped by depth to the middle of each
  /// shape (`BlurRecipe.variesWithDepth`) does. The geometry holds it
  /// coarsely there ([GlassReach.interiorTexel]).
  final bool interior;

  /// The room a buffer keeps around its shapes, in logical pixels.
  double get room => max(0.5 / devicePixelRatio, contourOutset);

  /// How deep into the glass and how far out of it the geometry is tiled,
  /// in device pixels.
  GlassReach get reach => GlassReach(
    inward: inward,
    exactInward: exactInward,
    outward: room * devicePixelRatio + 1,
    coarseTexel: devicePixelRatio >= 2 ? 4 : 2,
    interiorTexel: interior ? Tiling.size : 0,
  );

  /// Whether geometry encoded for this need serves [other].
  bool covers(GeometryNeed other) =>
      devicePixelRatio == other.devicePixelRatio &&
      contourOutset == other.contourOutset &&
      leans == other.leans &&
      inward >= other.inward &&
      (interior || !other.interior);

  @override
  bool operator ==(Object other) =>
      other is GeometryNeed &&
      other.devicePixelRatio == devicePixelRatio &&
      other.inward == inward &&
      other.contourOutset == contourOutset &&
      other.leans == leans &&
      other.interior == interior;

  @override
  int get hashCode =>
      Object.hash(devicePixelRatio, inward, contourOutset, leans, interior);
}

/// Where the final shader takes the glass's geometry from: the distance to
/// its edge, its normal and half its thickness at a pixel of the geometry
/// buffer. The geometry is one function of the shapes and the pixel
/// (gpu/sdf.glsl), and the two cases are the two ways to have its value:
/// worked out at the fragment, or read from the atlas that holds it.
///
/// What the glass is decides which, never whether it moves: glass that is
/// one shape is [ComputedGeometry] at rest and in motion, and anything else
/// (several shapes, a fused body, the glass of a group) is
/// [AtlasGeometry]. The shader variant follows from the case
/// ([FinalShaderVariant.shape]).
@internal
@immutable
sealed class GlassGeometry {
  const GlassGeometry();
}

/// The geometry in an atlas (geometry_tiling.dart), and the looks beside it
/// where the shapes' appearances differ.
@internal
final class AtlasGeometry extends GlassGeometry {
  /// The geometry in the atlas of [lease].
  const AtlasGeometry(this.lease);

  /// The atlas of glass that has no geometry yet, which no renderer lent.
  static final AtlasGeometry none = AtlasGeometry(
    AtlasLease(image: transparentPixel, place: AtlasLayout.unplaced),
  );

  /// The atlas, lent by the renderer that drew it.
  final AtlasLease lease;

  @override
  bool operator ==(Object other) =>
      other is AtlasGeometry && other.lease == lease;

  @override
  int get hashCode => lease.hashCode;
}

/// The geometry of glass that is one shape, which the shader works out at
/// each fragment (shape_geometry.glsl): nothing is tiled, drawn into a page
/// or submitted for it.
@internal
final class ComputedGeometry extends GlassGeometry {
  /// The geometry of [shape], one shape in the geometry buffer's pixels.
  ComputedGeometry(ShapeSet shape)
    : assert(shape.count == 1, 'The shader works out one shape.'),
      shapeData = shape.shapes,
      rseData = List.unmodifiable([
        ...shape.superellipses,
        ...shape.superellipsesLower,
      ]),
      inner = List.unmodifiable(switch (Tiling.innerBoxOf(shape, 0)) {
        (final width, final height, final radius) => [
          width,
          height,
          radius,
          shape.at(0, ShapeLane.distanceScale),
        ],
        null => const [0.0, 0.0, 0.0, 0.0],
      });

  /// uShapeData: the shape's row.
  final List<double> shapeData;

  /// uRseData: its superellipse, then a pair's bottom half.
  final List<double> rseData;

  /// uShapeInner: the rounded box it holds and its distance scale, zeros
  /// where none is known.
  final List<double> inner;

  @override
  bool operator ==(Object other) =>
      other is ComputedGeometry &&
      listEquals(other.shapeData, shapeData) &&
      listEquals(other.rseData, rseData) &&
      listEquals(other.inner, inner);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(shapeData),
    Object.hashAll(rseData),
    Object.hashAll(inner),
  );
}

/// What glass reads by its depth from the edge of a capsule of its bounds,
/// in device pixels: how far outside itself it reads the backdrop at its
/// edge and how deep that reaches, half the center line both point away from
/// (positive along x, negative along y) and half the short side of the
/// material, and how far apart it parts the colors and how deep that fades.
@internal
typedef GlassEdgeReads = ({
  double pull,
  double pullDepth,
  double line,
  double halfMinor,
  double aberration,
  double aberrationDepth,
});

/// What the final shader shades: the glass's geometry and where its buffer
/// lies, with what the glass's settings give the bevel.
@internal
@immutable
final class GeometryBinding {
  /// Creates the binding. Rects, points and sizes are in device pixels.
  const GeometryBinding({
    required this.source,
    required this.origin,
    required this.size,
    required this.refractionHeight,
    required this.fitsShape,
    required this.materialCenter,
    this.edge = plainEdge,
  });

  /// The [edge] of glass that neither pulls nor parts colors.
  static const GlassEdgeReads plainEdge = (
    pull: 0,
    pullDepth: 0,
    line: 0,
    halfMinor: 0,
    aberration: 0,
    aberrationDepth: 0,
  );

  /// Where the shader takes the geometry from.
  final GlassGeometry source;

  /// Where the geometry buffer's top-left lies.
  final Offset origin;

  /// The geometry buffer's size, one texel a pixel.
  final Size size;

  /// How far in the refraction reaches.
  final double refractionHeight;

  /// Whether refraction fits the shape.
  final bool fitsShape;

  /// The material's center, in the matte.
  final Offset materialCenter;

  /// uBackdropPull and uBackdropAberration.
  final GlassEdgeReads edge;

  @override
  bool operator ==(Object other) =>
      other is GeometryBinding &&
      other.source == source &&
      other.origin == origin &&
      other.size == size &&
      other.refractionHeight == refractionHeight &&
      other.fitsShape == fitsShape &&
      other.materialCenter == materialCenter &&
      other.edge == edge;

  @override
  int get hashCode => Object.hash(
    source,
    origin,
    size,
    materialCenter,
  );
}

/// From fragment coordinates to the matte, both in device pixels, and the
/// part of the matte past which the backdrop the shader reads holds nothing.
@internal
@immutable
final class MatteMapping {
  /// The mapping [toMatte] (basis x.x, y.x, x.y, y.y, then offset) and the
  /// device rect [backdropBounds] of the matte.
  const MatteMapping(this.toMatte, this.backdropBounds);

  /// The mapping from the fragments of a draw whose coordinate zero lies at
  /// [origin] on the screen, in device pixels, one fragment [targetShare] of
  /// them, through [screenToGlass], from the screen's logical pixels to the
  /// glass's, into the matte. [backdropBounds] is in the glass's logical
  /// pixels, null for none.
  factory MatteMapping.of(
    Matrix4 screenToGlass, {
    required double devicePixelRatio,
    Offset origin = Offset.zero,
    double targetShare = 1,
    Rect? backdropBounds,
  }) {
    final dpr = devicePixelRatio;
    final o = MatrixUtils.transformPoint(screenToGlass, Offset.zero);
    final ax = MatrixUtils.transformPoint(screenToGlass, const Offset(1, 0));
    final ay = MatrixUtils.transformPoint(screenToGlass, const Offset(0, 1));
    final bounds = backdropBounds ?? Rect.largest;
    return MatteMapping(
      (
        (ax.dx - o.dx) * targetShare,
        (ay.dx - o.dx) * targetShare,
        (ax.dy - o.dy) * targetShare,
        (ay.dy - o.dy) * targetShare,
        o.dx * dpr + (ax.dx - o.dx) * origin.dx + (ay.dx - o.dx) * origin.dy,
        o.dy * dpr + (ax.dy - o.dy) * origin.dx + (ay.dy - o.dy) * origin.dy,
      ),
      bounds.scaled(dpr),
    );
  }

  /// This mapping wherever on the screen the glass lies: equal as it moves,
  /// but for what the move rounds off ([steady]).
  MatteMapping get anywhere {
    final (xx, yx, xy, yy, _, _) = toMatte;
    return MatteMapping(
      (steady(xx), steady(yx), steady(xy), steady(yy), 0, 0),
      steadyRect(backdropBounds),
    );
  }

  /// Maps nothing anywhere: the mapping before the glass has a place.
  static const MatteMapping none = MatteMapping((0, 0, 0, 0, 0, 0), Rect.zero);

  /// uFilterToMatteBasis and uFilterToMatteOffset.
  final (double, double, double, double, double, double) toMatte;

  /// uBackdropBounds.
  final Rect backdropBounds;

  @override
  bool operator ==(Object other) =>
      other is MatteMapping &&
      other.toMatte == toMatte &&
      other.backdropBounds == backdropBounds;

  @override
  int get hashCode => Object.hash(toMatte, backdropBounds);
}

/// What the final shader reads under the glass, and the uniforms that say
/// so; each reading answers its own, the backdrop's by default.
@internal
@immutable
sealed class GlassReading {
  const GlassReading();

  static const _clear = <double>[0, 0, 0, 0];

  static final _noCopy = noCopyLanes();

  /// uBackdropOrigin: where a paint's fragment zero lies on the screen;
  /// zero for a filter, whose fragments start there.
  Offset get origin => Offset.zero;

  /// Device pixels per fragment.
  int get targetShare => 1;

  /// How the copy it reads lies in the texture it samples.
  CopyTexels get texels => const OwnTexels();

  /// uCopy, by CopyLane: no levels where it reads no copy.
  List<double> get copy => _noCopy;

  /// uSize of a paint; a filter's is the engine's.
  Size? get size => null;

  /// The image a paint samples; a filter samples its input.
  ui.Image? get image => null;

  /// The opaque color in place of the backdrop, or none.
  List<double> get solid => _clear;
}

/// The backdrop a filter is given: the screen's, or a layer's corner the
/// filter reads as the screen.
@internal
final class BackdropReading extends GlassReading {
  /// The reading.
  const BackdropReading();
}

/// A copy of the backdrop: where a paint's fragment zero lies on the screen
/// ([origin]), the device pixels of a fragment ([targetShare]), how the copy
/// lies in the texture it samples ([texels]), uCopy ([copy]), and a paint's
/// [size] and [image].
@internal
final class CopyReading extends GlassReading {
  /// Creates the reading.
  const CopyReading({
    required this.origin,
    required this.targetShare,
    required this.texels,
    required this.copy,
    required this.size,
    required this.image,
  });

  @override
  final Offset origin;

  @override
  final int targetShare;

  @override
  final CopyTexels texels;

  @override
  final List<double> copy;

  @override
  final Size? size;

  @override
  final ui.Image? image;

  @override
  bool operator ==(Object other) =>
      other is CopyReading &&
      identical(other.image, image) &&
      other.origin == origin &&
      other.targetShare == targetShare &&
      other.texels == texels &&
      listEquals(other.copy, copy) &&
      other.size == size;

  @override
  int get hashCode => Object.hash(
    identityHashCode(image),
    origin,
    targetShare,
    texels,
    Object.hashAll(copy),
    size,
  );
}

/// An opaque color in place of the backdrop, for glass painted as a rect.
@internal
final class SolidReading extends GlassReading {
  /// Reads [color] over a target of [size] device pixels.
  const SolidReading(this.color, this.size);

  /// The color, in extended sRGB.
  final ui.Color color;

  /// uSize: only backdrop reads divide by it, so any nonzero size works.
  @override
  final Size size;

  @override
  List<double> get solid => [color.r, color.g, color.b, 1];

  @override
  bool operator ==(Object other) =>
      other is SolidReading && other.color == color && other.size == size;

  @override
  int get hashCode => Object.hash(color, size);
}

/// The scroll edge the band variant draws: uBand.
@internal
@immutable
final class BandUniforms {
  /// Uniforms of [floats], by [BandLane].
  const BandUniforms(this.floats);

  /// uBand, by [BandLane].
  final List<double> floats;

  @override
  bool operator ==(Object other) =>
      other is BandUniforms && listEquals(other.floats, floats);

  @override
  int get hashCode => Object.hashAll(floats);
}

/// The final shader's samplers, in the order the core
/// (liquid_glass_final_render_core.glsl) declares them, which is the order
/// `setImageSampler` binds them in: a variant declares those it reads.
///
/// `FragmentShader.getImageSampler` counts samplers in the order the
/// program's reflection lists them, which is not that order (Flutter 3.47):
/// in a variant with looks it can put the backdrop third.
@internal
enum FinalSampler {
  /// What the glass reads.
  backdrop('uBackgroundTexture'),

  /// The atlas, filtered.
  atlas('uAtlas'),

  /// The atlas, texel by texel.
  table('uAtlasTable'),

  /// The tint beside the atlas.
  lookTint('uLookTint'),

  /// The response beside the atlas.
  lookResponse('uLookResponse'),

  /// The color model weights beside the atlas.
  lookWeights('uLookWeights');

  const FinalSampler(this.uniform);

  /// Its name in the core.
  final String uniform;
}

/// Where a final shader variant takes each uniform the glass writes: floats
/// read from its program by name, samplers in [FinalSampler]'s order.
@internal
final class FinalLayout {
  /// The layout of [shader], a shader of [variant].
  FinalLayout(ui.FragmentShader shader, FinalShaderVariant variant)
    : size = uniformAt(shader, 'uSize'),
      geometry = uniformAt(shader, 'uGeometry'),
      face = uniformAt(shader, 'uFace'),
      mapping = uniformAt(shader, 'uMapping'),
      colorModels = uniformAt(shader, 'uRecipes'),
      atlasPlace = variant.shape ? null : uniformAt(shader, 'uAtlasPlace'),
      shape = variant.shape
          ? (
              data: uniformAt(shader, 'uShapeData'),
              rse: uniformAt(shader, 'uRseData'),
              inner: uniformAt(shader, 'uShapeInner'),
            )
          : null,
      effects = uniformAt(shader, 'uEffects'),
      copy = uniformAt(shader, 'uCopy'),
      band = variant.band ? uniformAt(shader, 'uBand') : null,
      glows = variant.glowSlots > 0 ? uniformAt(shader, 'uGlows') : null,
      lookCount = variant.kind.looks.count;

  /// The float index of uSize.
  final int size;

  /// The float index of uGeometry.
  final int geometry;

  /// The float index of uFace.
  final int face;

  /// The float index of uMapping.
  final int mapping;

  /// The float index of uRecipes.
  final int colorModels;

  /// The float index of uAtlasPlace, in the variants that read an atlas.
  final int? atlasPlace;

  /// The float indices of uShapeData, uRseData and uShapeInner, in the
  /// variants that work one shape out.
  final ({int data, int rse, int inner})? shape;

  /// The float index of uEffects.
  final int effects;

  /// The float index of uCopy.
  final int copy;

  /// uBand, in the band variant.
  final int? band;

  /// uGlows, in the variants that light glows.
  final int? glows;

  /// How many looks the variant reads beside the atlas.
  final int lookCount;

  /// Binds [backdrop] to [shader], a shader of this layout's variant, and in
  /// a variant that reads an atlas, [atlas] and the first [lookCount] of
  /// [looks].
  ///
  /// Bound bilinear: up to Flutter 3.47 a filter's input samples as the
  /// image here says (see bilinearShaderFilter). The atlas's strips are read
  /// filtered and the looks as the geometry beside them; the table texel by
  /// texel, except where a texture has one filter for all its samplers
  /// (FlutterGpuGeometryRenderer.atlasTableFilter).
  void bind(
    ui.FragmentShader shader,
    ui.Image backdrop, {
    ui.Image? atlas,
    List<ui.Image> looks = const [],
  }) {
    shader.setImageSampler(
      FinalSampler.backdrop.index,
      backdrop,
      filterQuality: FilterQuality.low,
    );
    if (atlasPlace == null) return;
    assert(atlas != null, 'A variant that reads an atlas is bound one.');
    shader
      ..setImageSampler(
        FinalSampler.atlas.index,
        atlas!,
        filterQuality: FilterQuality.low,
      )
      ..setImageSampler(
        FinalSampler.table.index,
        atlas,
        filterQuality: FlutterGpuGeometryRenderer.atlasTableFilter,
      );
    for (var i = 0; i < min(lookCount, looks.length); i++) {
      shader.setImageSampler(
        FinalSampler.lookTint.index + i,
        looks[i],
        filterQuality: FilterQuality.low,
      );
    }
  }
}

/// The glass's final shaders and the code that writes their draws.
///
/// A shader filter takes its uniforms when it is first converted, which a
/// scene may do frames after it was made, and a paint when it records. So
/// every filter made here is converted at once and holds its draw: a later
/// draw written to the same shader cannot reach it.
@internal
final class GlassShading {
  /// Shades with [shaders], one per [FinalShaderVariant.all].
  GlassShading(this.shaders)
    : _layouts = List<FinalLayout?>.filled(shaders.length, null);

  /// The shaders, by variant.
  final List<ui.FragmentShader> shaders;

  final List<FinalLayout?> _layouts;

  /// A filter that draws [draw] over its input.
  ui.ImageFilter filter(GlassDraw draw) => shaderFilterNow(_write(draw));

  /// Draws [rect] with [draw] on [canvas]. Its edge is hard, as a filter's
  /// clip cuts.
  void paintRect(ui.Canvas canvas, Rect rect, GlassDraw draw) {
    final paint = ui.Paint()
      ..shader = _write(draw)
      ..isAntiAlias = false;
    canvas.drawRect(rect, paint);
  }

  ui.FragmentShader _write(GlassDraw draw) {
    final shader = shaders[draw.variant];
    final layout = _layouts[draw.variant] ??= FinalLayout(
      shader,
      FinalShaderVariant.all[draw.variant],
    );
    assert(
      (layout.shape != null) == (draw.geometry.source is ComputedGeometry),
      'A draw takes the variant of its geometry.',
    );
    void put(int at, List<double> values) => putFloats(shader, at, values);

    final face = draw.face;
    final binding = draw.geometry;
    final toMatte = draw.mapping.toMatte;
    final bounds = draw.mapping.backdropBounds;
    final reading = draw.reading;
    final GlassReading(:origin, :targetShare, :size, :image) = reading;
    if (size != null) put(layout.size, [size.width, size.height]);
    putLanes(shader, layout.geometry, GeometryLane.values, {
      GeometryLane.geometryOffset: [binding.origin.dx, binding.origin.dy],
      GeometryLane.geometrySize: [binding.size.width, binding.size.height],
      GeometryLane.materialCenter: [
        binding.materialCenter.dx,
        binding.materialCenter.dy,
      ],
      GeometryLane.refractionHeight: [binding.refractionHeight],
      GeometryLane.refractionFits: [if (binding.fitsShape) 1 else 0],
    });
    put(layout.face, face.face);
    putLanes(shader, layout.mapping, MappingLane.values, {
      MappingLane.filterToMatteBasis: [
        toMatte.$1,
        toMatte.$2,
        toMatte.$3,
        toMatte.$4,
      ],
      MappingLane.backdropBounds: [
        bounds.left,
        bounds.top,
        bounds.right,
        bounds.bottom,
      ],
      MappingLane.filterToMatteOffset: [toMatte.$5, toMatte.$6],
      MappingLane.backdropOrigin: [origin.dx, origin.dy],
    });
    put(layout.colorModels, face.colorModels);
    putLanes(shader, layout.effects, EffectsLane.values, {
      EffectsLane.solidBackdrop: reading.solid,
      EffectsLane.backdropReduced: [reading.texels.encoded],
      EffectsLane.backdropPull: [
        binding.edge.pull,
        binding.edge.pullDepth,
        binding.edge.line,
        binding.edge.halfMinor,
      ],
      EffectsLane.backdropAberration: [
        binding.edge.aberration,
        binding.edge.aberrationDepth,
      ],
      EffectsLane.glowCount: [draw.glows.count.toDouble()],
    });
    if (layout.glows case final at? when draw.glows.count > 0) {
      put(at, draw.glows.floats);
    }
    put(layout.copy, reading.copy);
    if (layout.band case final at?) put(at, draw.band!.floats);
    switch (binding.source) {
      case ComputedGeometry(:final shapeData, :final rseData, :final inner):
        final at = layout.shape!;
        put(at.data, shapeData);
        put(at.rse, rseData);
        put(at.inner, inner);
        layout.bind(shader, image ?? transparentPixel);
      case AtlasGeometry(
        lease: AtlasLease(image: final atlas, :final place, :final looks),
      ):
        putLanes(shader, layout.atlasPlace!, AtlasPlaceLane.values, {
          AtlasPlaceLane.tableOrigin: [
            place.tableX.toDouble(),
            place.tableY.toDouble(),
          ],
          AtlasPlaceLane.textureSize: [
            place.width.toDouble(),
            place.height.toDouble(),
          ],
        });
        layout.bind(shader, image ?? atlas, atlas: atlas, looks: looks);
    }
    return shader;
  }
}

double _saturatingSmoothstep(double depth) => depth * 1.001 + 0.01;

const double _inwardBucketGrowth = 1.5;

/// How the copy a draw reads lies in the texture it samples, against the
/// draw's fragments: what the final shader decodes from uBackdropReduced.
@internal
@immutable
sealed class CopyTexels {
  const CopyTexels();

  /// The float the shader takes (EffectsLane.backdropReduced).
  double get encoded;
}

/// Every fragment reads its own texel of the copy.
@internal
final class OwnTexels extends CopyTexels {
  /// Every fragment reads its own texel.
  const OwnTexels();

  @override
  double get encoded => 0;

  @override
  bool operator ==(Object other) => other is OwnTexels;

  @override
  int get hashCode => (OwnTexels).hashCode;
}

/// An image copy at fewer pixels than the screen, which the draw's size
/// stretches over as many fragments as device pixels.
@internal
final class StretchedTexels extends CopyTexels {
  /// An image copy the draw stretches.
  const StretchedTexels();

  @override
  double get encoded => 1;

  @override
  bool operator ==(Object other) => other is StretchedTexels;

  @override
  int get hashCode => (StretchedTexels).hashCode;
}

/// A copy in the top-left corner of the layer the draw filters, each of its
/// texels [perTexel] fragments along each side, more than one.
@internal
final class CornerTexels extends CopyTexels {
  /// A corner copy of [perTexel] fragments a texel.
  const CornerTexels(this.perTexel)
    : assert(
        perTexel > 1,
        'A texel of a corner copy spans more than one fragment.',
      );

  /// The fragments a texel spans along each side.
  final int perTexel;

  @override
  double get encoded => perTexel.toDouble();

  @override
  bool operator ==(Object other) =>
      other is CornerTexels && other.perTexel == perTexel;

  @override
  int get hashCode => perTexel.hashCode;
}

/// The final shader's uCopy, by [CopyLane], for a read of no levels, each
/// copy pixel [share] device pixels along each side.
@internal
List<double> noCopyLanes({int share = 1}) =>
    _noLevels[share] ??= laneBlock(CopyLane.values, {
      for (final lane in CopyLane.values)
        lane: lane == CopyLane.levelShare
            ? [share.toDouble()]
            : List<double>.filled(lane.width, 0),
    });

final _noLevels = <int, List<double>>{};
