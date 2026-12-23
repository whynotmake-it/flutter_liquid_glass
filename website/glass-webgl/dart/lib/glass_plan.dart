import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/ios27/resolve_glass.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';
import 'package:liquid_glass_renderer/src/rendering/rounded_superellipse_parameters.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

import 'package:glass_webgl_laws/level_passes.dart';
import 'package:glass_webgl_laws/request.dart';

typedef Uniforms = Map<String, List<double>>;

typedef CopyPlan = ({
  Rect box,
  int share,
  int width,
  int height,
  int textureWidth,
  int textureHeight,
  double blurSigma,
  double blurReach,
  List<LevelPass> passes,
});

typedef AtlasPlan = ({
  int width,
  int height,
  int columns,
  int rows,
  int looks,
  int shapes,
  double reach,
  Uniforms block,
});

typedef ShadowPlan = ({
  Color color,
  Rect rect,
  double sigma,
  double visibility,
  Uniforms outline,
  Uniforms cut,
});

typedef GlassPlan = ({
  CopyPlan copy,
  AtlasPlan? atlas,
  List<ShadowPlan> shadows,
  String program,
  Uniforms uniforms,
  Rect rect,
});

const _policy = PlanPolicy();

GlassPlan? planGlass({
  required LiquidGlassSettings settings,
  required LiquidGlassThemeData theme,
  required List<RequestedShape> shapes,
  required double blend,
  required Size screen,
  required double devicePixelRatio,
}) {
  final dpr = devicePixelRatio;
  final view = ViewPixels(dpr);
  final resolved = resolveGlass(settings, theme);
  final bounds = shapes
      .map((shape) => shape.rect)
      .reduce((a, b) => a.expandToInclude(b));
  final shortSide = shapes.map((shape) => shape.rect.shortestSide).reduce(min);
  final optics = resolved.lens?.opticsAt(shortSide) ?? resolved.optics;
  final system = optics.drawnSystem;

  final appearances = ShapeAppearances.of([
    for (final shape in shapes)
      shownAppearance(
        null,
        layerDefault: resolved.appearance,
        visibility: shape.visibility,
        tint: shape.tint,
      ).wear(shape.rect.size),
  ], resolved.appearance.wornByNone);
  if (!appearances.all.any((appearance) => appearance.shows)) return null;
  final fallback = resolved.appearance.wornByNone;
  final blurModel = appearances.shaded.first.colorModel;
  final slots = colorModelSlots(appearances.all, fallback);
  final edges = recipeEdges(drawnRecipes(appearances.all, fallback), system);
  final rim =
      appearances.shaded
          .map((appearance) => appearance.colorModel)
          .whereType<WornDirect>()
          .firstOrNull
          ?.rim ??
      DirectRim.none;

  final recipes = _blurRecipes(optics, blurModel, max(1, shortSide), system);
  final need = GeometryNeed.of(
    optics,
    devicePixelRatio: dpr,
    rim: rim,
    edges: edges,
    interior: optics.lens.dispersion == 0 && recipes.blur.variesWithDepth,
  );
  final material = bounds.inflate(need.contourOutset);

  final buffer = view.bufferOf(material, need.room);
  final set = _encode(shapes, appearances.all, blend: blend, dpr: dpr);
  final largest = shapes.reduce(
    (a, b) =>
        a.rect.width * a.rect.height >= b.rect.width * b.rect.height ? a : b,
  );
  final turn = need.leans && largest.rect.shortestSide > GlassShift.leanAbove
      ? ShapeSet.centerTurn
      : 0.0;
  final placed = ShapeSet.join([(set, -buffer.topLeft * dpr)]);
  final computed = geometryKindOf([
    ShapeCensus(
      shapes: placed.count,
      looks: appearances is! OneAppearance,
      leans: turn > 0,
    ),
  ]) is ComputedShape;
  final whole = view.wholeSized(buffer);
  final atlas = computed
      ? null
      : _atlasOf(
          placed,
          whole.size * dpr,
          turn: turn,
          outward: need.reach.outward,
          looks: switch (appearances) {
            OneAppearance() => null,
            final differing => (
              shapeLooks(
                placed.appearances,
                colorModels: slots,
                tintOnly: differing is TintedAppearances,
              ),
              differing is TintedAppearances ? 1 : 3,
            ),
          },
        );

  final (:levels, :blur) = _copyBlur(recipes, dpr);
  final levelled = levels == null || optics.lens.dispersion != 0
      ? null
      : CopyNeed.levelled(
          levels,
          devicePixelRatio: dpr,
          maxShare: _policy.maxCopyShare,
          fittedBlur: optics.blur == null,
          captureShare: recipes.blur.captureShare,
        );
  final blurSigma = levelled == null
      ? optics.blurBy.blurSigmaAt(
          blurModel,
          dpr,
          shapeShortSide: max(1, shortSide),
        )
      : 0.0;
  final copyNeed =
      levelled ??
      CopyNeed.blurred(
        blurSigma,
        devicePixelRatio: dpr,
        maxShare: _policy.maxCopyShare,
      );
  final reads = material
      .inflate(_shiftReach(optics, material) + 1)
      .inflate(
        levelled == null
            ? (blurSigma > 0 ? ImpellerBlur.reach(blurSigma, dpr) : 0)
            : copyNeed.reachAt(dpr),
      );
  final page = Offset.zero & screen;
  if (reads.intersect(page).isEmpty) return null;
  final layout = ReadLayout.resolve(
    devicePixelRatio: dpr,
    askedShare: copyNeed.share,
    atScreen: false,
    reads: reads,
    screen: page,
    clip: null,
    nestsGlass: false,
    shaderFrost: 0,
    frostLeftOut: 0,
    filter: null,
    imageBlur: blurSigma > 0 ? blurSigma : null,
    levels: copyNeed.levels,
  ).withRoom(reads, page, held: null, blursInPlace: false);
  final place = ImagePlace(layout, Offset.zero);
  final (textureWidth, textureHeight) = ImagePlace.reservedOf(layout);
  final (copyWidth, copyHeight) = ImagePlace.sizeOf(layout);
  final share = place.share;
  final strip = place.levels;
  final gaussian = _gaussianOf(
    ImpellerBlur.deviceSigma(blurSigma, dpr) / share,
  );

  final models = colorModelFamily(appearances.shaded);
  final variant =
      FinalShaderVariant.all[FinalShaderVariant.indexOf(
        appearances.kind,
        models,
        shape: computed,
        aberrates: optics.lens.drawnAberration != 0,
      )];
  final face = GlassFace.of(
    settings: optics,
    appearance: appearances.face,
    colorModels: slots,
    devicePixelRatio: dpr,
    blurs: optics.blurBy.blursWearing(blurModel),
    rim: rim,
    edges: edges,
  );
  final mapping = MatteMapping.of(
    Matrix4.identity(),
    devicePixelRatio: dpr,
    origin: place.zero,
    backdropBounds: view.bucket(material),
  );
  final reading = CopyReading(
    origin: place.zero,
    targetShare: 1,
    texels: share > 1 ? const StretchedTexels() : const OwnTexels(),
    copy: copyLanes(
      strip: strip,
      blur: blur,
      at: place.levelAt,
      texels: 1 / share,
      share: share,
    ),
    size: Size(
      textureWidth * share.toDouble(),
      textureHeight * share.toDouble(),
    ),
    image: null,
  );

  return (
    copy: (
      box: place.replayed.rect,
      share: share,
      width: copyWidth,
      height: copyHeight,
      textureWidth: textureWidth,
      textureHeight: textureHeight,
      blurSigma: gaussian.sigma,
      blurReach: gaussian.reach,
      passes: strip == null
          ? const []
          : levelPasses(
              strip,
              place.levelAt,
              texture: Size(textureWidth.toDouble(), textureHeight.toDouble()),
              fills: place.fillDrawsFor(
                fillReads: reads,
                bandFillReads: Rect.zero,
              ),
            ),
    ),
    atlas: atlas,
    shadows: [
      for (final shape in shapes)
        ..._shadowsOf(shape, resolved.shadows, dpr: dpr),
    ],
    program: variant.name,
    uniforms: _uniformsOf(
      optics: optics,
      face: place.blursOrFills ? face.fadedByAlpha : face,
      bounds: bounds,
      buffer: whole,
      dpr: dpr,
      mapping: mapping,
      reading: reading,
      computed: computed ? ComputedGeometry(placed) : null,
      atlas: atlas,
    ),
    rect: whole.scaleBy(dpr).intersect(place.replayed.rect),
  );
}

extension on Rect {
  Rect scaleBy(double by) =>
      Rect.fromLTRB(left * by, top * by, right * by, bottom * by);
}

({BlurRecipe blur, BlurFillRecipe fill}) _blurRecipes(
  GlassOptics optics,
  WornColorModel model,
  double shortSide,
  GlassSystem system,
) {
  if (optics.blur case final sigma?) {
    const flat = (depth: 0.0, strength: 1.0);
    return (
      blur: BlurRecipe(
        radius: max(sigma, 0) * ImpellerBlur.deliveredFraction,
        unit: 1,
        stops: const [flat, flat, flat, flat],
      ),
      fill: BlurFillRecipe.none,
    );
  }
  final recipe = recipeOf((
    look: blurLookOf(model.blursAs),
    side: shortSide,
    greyTint: switch (model) {
      WornRecipe(:final look) => look.greyTint,
      WornDirect() => false,
    },
  ), system);
  return (blur: recipe.blur, fill: recipe.blurFill);
}

({CopyLevels? levels, GlassBlur blur}) _copyBlur(
  ({BlurRecipe blur, BlurFillRecipe fill}) recipes,
  double dpr,
) {
  final (:blur, :fill) = recipes;
  double sigma(double strength) => blur.radius * strength * blur.unit;
  final stops = blur.stops;
  final deep = sigma(stops[0].strength);
  final rim = sigma(stops[1].strength);
  final fills =
      fill.radius > 0 &&
      (fill.lighten > 0 || fill.darken > 0 || fill.cover > 0);
  final levels = CopyLevels(
    least: min(deep, rim),
    most: max(deep, rim),
    fill: fills ? fill.radius * fill.unit : 0,
    margin: blur.margin,
  );
  return (
    levels: levels.blurs || levels.fills ? levels : null,
    blur: GlassBlur(
      sigmas: [for (final stop in stops) sigma(stop.strength) * dpr],
      depths: [for (final stop in stops.skip(1)) stop.depth * dpr],
      fillMix: [
        clampDouble(fill.lighten, 0, 1),
        clampDouble(fill.darken, 0, 1),
        clampDouble(fill.cover, 0, 1),
      ],
    ),
  );
}

double _shiftReach(GlassOptics optics, Rect material) {
  final shift = min(
    optics.drawnRefractionAmount,
    (optics.refractionFitsShape
            ? GlassShift.fittedShift
            : GlassShift.clearShift) *
        material.shortestSide /
        2,
  );
  final displacement =
      shift * (1 + optics.lens.dispersion.abs() * GlassShift.dispersionSpread);
  final revealed =
      (1 / (1 - optics.lens.drawnShrink) - 1) * material.longestSide / 2;
  return displacement +
      revealed +
      optics.lens.drawnPull +
      optics.lens.drawnAberration;
}

/// The Gaussian that draws as Impeller's of [sigma] pixels does, and how far
/// it reads: Impeller leaves the last sample of a wide kernel out, and a
/// blur it draws from fewer pixels spreads as far as one of them more.
({double sigma, double reach}) _gaussianOf(double sigma) {
  if (sigma <= 0) return (sigma: 0, reach: 0);
  final step = ImpellerBlur.share(sigma);
  final radius = (sqrt(3) * sigma / step).roundToDouble();
  final reach = (radius >= 3 ? radius - 1 : radius) * step;
  return step == 1
      ? (sigma: sigma, reach: reach)
      : (sigma: sqrt(sigma * sigma + step * step / 4), reach: reach + step);
}

ShapeSet _encode(
  List<RequestedShape> shapes,
  List<WornAppearance> appearances, {
  required double blend,
  required double dpr,
}) {
  final rows = <double>[];
  final superellipses = <double>[];
  final lower = <double>[];
  final boxes = <double>[];
  for (final (index, shape) in shapes.indexed) {
    final size = steadySize(shape.rect.size);
    final outline = shape.outline;
    if (outline.isPair) {
      final halves = roundedSuperellipsePairParameters(
        size,
        outline.cornerRadius,
        outline.bottomCornerRadius,
        scale: dpr,
      );
      superellipses.addAll(halves.top.floats);
      lower.addAll(halves.geometryBottomFloats);
    } else {
      superellipses.addAll(
        roundedSuperellipseParameters(
          size,
          outline.cornerRadius,
          scale: dpr,
        ).floats,
      );
      lower.addAll(List<double>.filled(ShapeSet.squircleFloats, 0));
    }
    final center = steadyOffset(shape.rect.center) * dpr;
    rows.addAll(
      ShapeSet.row(
        type: outline.rawType,
        width: size.width * dpr,
        height: size.height * dpr,
        radius: outline.cornerRadius * dpr,
        center: center,
        blend: blend * dpr,
        startsGroup: index == 0,
      ),
    );
    final half = size.center(Offset.zero) * dpr;
    boxes.addAll([
      center.dx - half.dx,
      center.dy - half.dy,
      center.dx + half.dx,
      center.dy + half.dy,
    ]);
  }
  return ShapeSet.rows(
    shapes: rows,
    boxes: boxes,
    superellipses: superellipses,
    superellipsesLower: lower,
    appearances: appearances,
  );
}

List<double> _padded(List<double> floats, int length) => [
  ...floats,
  ...List<double>.filled(length - floats.length, 0),
];

AtlasPlan _atlasOf(
  ShapeSet shapes,
  Size size, {
  required double turn,
  required double outward,
  required (ShapeLooks, int)? looks,
}) {
  final width = size.width.round();
  final height = size.height.round();
  final columns = (width / atlasTileSize).ceil();
  final rows = (height / atlasTileSize).ceil();
  const most = geometryMaxShapesPerDraw;
  final count = shapes.count;
  final tints = <double>[];
  final responses = <double>[];
  if (looks case (final looks, _)) {
    for (var i = 0; i < count; i++) {
      final at = looks.lookOf[i] * ShapeLooks.lookFloats;
      final tint = at + laneOffset(LookLane.values, LookLane.tint);
      final response = at + laneOffset(LookLane.values, LookLane.saturation);
      tints.addAll(looks.looks.sublist(tint, tint + 4));
      responses.addAll(looks.looks.sublist(response, response + 4));
    }
  }
  return (
    width: width,
    height: height,
    columns: columns,
    rows: rows,
    looks: looks?.$2 ?? 0,
    shapes: count,
    reach: outward + shapes.smoothingOf(Iterable.generate(count)),
    block: {
      'uShapeData': _padded(shapes.shapes, most * ShapeSet.rowFloats),
      'uRseData': [
        ..._padded(shapes.superellipses, most * ShapeSet.squircleFloats),
        ..._padded(shapes.superellipsesLower, most * ShapeSet.squircleFloats),
      ],
      'uShapeBounds': _padded(shapes.boxes, most * 4),
      'uShapeLens': _padded([
        for (var i = 0; i < count; i++) ...[shapes.lensOf(i), turn, outward, 0],
      ], most * 4),
      'uLookTints': _padded(tints, most * 4),
      'uLookResponses': _padded(responses, most * 4),
    },
  );
}

Uniforms _uniformsOf({
  required GlassOptics optics,
  required GlassFace face,
  required Rect bounds,
  required Rect buffer,
  required double dpr,
  required MatteMapping mapping,
  required CopyReading reading,
  required ComputedGeometry? computed,
  required AtlasPlan? atlas,
}) {
  final toMatte = mapping.toMatte;
  final backdrop = mapping.backdropBounds;
  final size = reading.size!;
  final lens = optics.lens;
  final pull = lens.drawnPull;
  final aberration = lens.drawnAberration;
  final bends = pull != 0 || aberration != 0;
  final line = (bounds.longestSide - bounds.shortestSide) / 2 * dpr;
  return {
    'uSize': [size.width, size.height],
    'uGeometry': laneBlock(GeometryLane.values, {
      GeometryLane.geometryOffset: [buffer.left * dpr, buffer.top * dpr],
      GeometryLane.geometrySize: [buffer.width * dpr, buffer.height * dpr],
      GeometryLane.materialCenter: [
        bounds.center.dx * dpr,
        bounds.center.dy * dpr,
      ],
      GeometryLane.refractionHeight: [optics.drawnRefractionHeight * dpr],
      GeometryLane.refractionFits: [if (optics.refractionFitsShape) 1 else 0],
    }),
    'uFace': face.face,
    'uMapping': laneBlock(MappingLane.values, {
      MappingLane.filterToMatteBasis: [
        toMatte.$1,
        toMatte.$2,
        toMatte.$3,
        toMatte.$4,
      ],
      MappingLane.backdropBounds: [
        backdrop.left,
        backdrop.top,
        backdrop.right,
        backdrop.bottom,
      ],
      MappingLane.filterToMatteOffset: [toMatte.$5, toMatte.$6],
      MappingLane.backdropOrigin: [reading.origin.dx, reading.origin.dy],
    }),
    'uRecipes': face.colorModels,
    'uEffects': laneBlock(EffectsLane.values, {
      EffectsLane.solidBackdrop: reading.solid,
      EffectsLane.backdropReduced: [reading.texels.encoded],
      EffectsLane.backdropPull: bends
          ? [
              pull * dpr,
              lens.pullDepth * dpr,
              if (bounds.width >= bounds.height) line else -line,
              bounds.shortestSide / 2 * dpr,
            ]
          : const [0, 0, 0, 0],
      EffectsLane.backdropAberration: bends
          ? [aberration * dpr, lens.aberrationDepth * dpr]
          : const [0, 0],
      EffectsLane.glowCount: [0],
    }),
    'uCopy': reading.copy,
    if (computed case ComputedGeometry(
      :final shapeData,
      :final rseData,
      :final inner,
    )) ...{
      'uShapeData': shapeData,
      'uRseData': rseData,
      'uShapeInner': inner,
    },
    if (atlas != null)
      'uAtlasPlace': laneBlock(AtlasPlaceLane.values, {
        AtlasPlaceLane.tableOrigin: [0, atlas.height.toDouble()],
        AtlasPlaceLane.textureSize: [
          atlasTextureWidth(atlas).toDouble(),
          atlasTextureHeight(atlas).toDouble(),
        ],
      }),
  };
}

int atlasTextureWidth(AtlasPlan atlas) => max(atlas.width, atlas.columns);

int atlasTextureHeight(AtlasPlan atlas) => atlas.height + atlas.rows;

Iterable<ShadowPlan> _shadowsOf(
  RequestedShape shape,
  List<ShapeShadow> shadows, {
  required double dpr,
}) sync* {
  final visibility = drawnVisibility(shape.visibility);
  if (visibility <= 0) return;
  final cast = castGlassShadows(shadows, shape.rect.size);
  final silhouette = LiquidGlassSilhouette.shape(shape.outline, shape.rect);
  for (final shadow in cast) {
    final sigma =
        Shadow.convertRadiusToSigma(shadow.blurRadius * visibility) * dpr;
    final body = shape.rect.shift(shadow.offset).inflate(shadow.spreadRadius);
    yield (
      color: shadow.color.withValues(alpha: shadow.color.a * visibility),
      rect: body.scaleBy(dpr),
      sigma: sigma,
      visibility: visibility,
      outline: _outlineOf(shape.outline, body.size, dpr),
      cut: {
        ..._outlineOf(shape.outline, silhouette.cutRect.size, dpr),
        'center': [
          silhouette.cutRect.center.dx * dpr,
          silhouette.cutRect.center.dy * dpr,
        ],
      },
    );
  }
}

Uniforms _outlineOf(LiquidShape outline, Size size, double dpr) {
  final set = _encode(
    [
      RequestedShape(
        outline: outline,
        rect: Rect.fromCenter(
          center: Offset.zero,
          width: size.width,
          height: size.height,
        ),
        tint: null,
        visibility: 1,
      ),
    ],
    [WornAppearance.unlit],
    blend: 0,
    dpr: dpr,
  );
  final ComputedGeometry(:shapeData, :rseData, :inner) = ComputedGeometry(set);
  return {'uShapeData': shapeData, 'uRseData': rseData, 'uShapeInner': inner};
}
