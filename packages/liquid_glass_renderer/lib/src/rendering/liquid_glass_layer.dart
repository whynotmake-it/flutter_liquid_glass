import 'dart:math';
import 'dart:ui' as ui;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/rendering/ancestor_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_rig.dart';
import 'package:liquid_glass_renderer/src/rendering/debug.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/filter_pass_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/final_shader_variant.dart';
import 'package:liquid_glass_renderer/src/rendering/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/rendering/frame_shapes.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_tiling.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_glow.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';
import 'package:liquid_glass_renderer/src/rendering/shape_set.dart';
import 'package:liquid_glass_renderer/src/rendering/tiling_drift.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';

/// The real glass layer: encodes its shapes' geometry (an atlas, or one
/// shape the final shader works out) and paints the final shader filter
/// over it.
class RenderLiquidGlassLayer extends LiquidGlassRenderObject
    with TransformTrackingRenderObjectMixin {
  /// Creates a glass layer that draws with the final shaders and builds its
  /// geometry with a renderer [glass] gives it, which it owns.
  RenderLiquidGlassLayer({
    required FullGlassReady glass,
    required super.devicePixelRatio,
    required super.settings,
    required super.defaultAppearance,
    required super.link,
    super.defaultShadows,
  }) : _glass = glass,
       finalShaders = glass.finalShaders(),
       _gpuGeometryRenderer = glass.geometryRenderer();

  @override
  ui.ImageFilter? get filterOverPaint => blurFilter;

  final FullGlassReady _glass;

  /// The final shaders, one per [FinalShaderVariant.all]; each draw takes
  /// the cheapest that shades it ([debugBackdropShader]).
  final List<FragmentShader> finalShaders;

  late final GlassShading _shading = GlassShading(finalShaders);

  final Set<String> _debugWarnings = {};

  void _debugWarn(String message) {
    if (!kDebugMode || !_debugWarnings.add(message)) return;
    debugPrint('liquid_glass_renderer: $message');
  }

  void _debugWarnShapeLimitExceeded() => _debugWarn(
    'a LiquidGlassLayer has more than '
    '$geometryMaxShapesPerDraw glass shapes that '
    'blend, lie within reach of each other, or carry their own '
    'appearances; the extra shapes are not drawn. Split the glass across '
    'several layers.',
  );

  void _debugWarnLookLimitExceeded() => _debugWarn(
    'a LiquidGlassLayer draws glass in more than $colorModelSlotCount '
    'looks; the glass past them draws with the look nearest its own. A '
    "look is the glass's kind at the size it wears it: glass of one kind "
    "looks alike up to a control's size and from a panel's, and each size "
    'between wears a look of its own. Split the glass across several '
    'layers.',
  );

  FinalShaderKind _kind({bool groupTints = false}) =>
      groupTints ? FinalShaderKind.tint : _appearances.kind;

  int? _bandVariant(
    GlassGeometry geometry, {
    bool groupTints = false,
    bool under = false,
  }) => FinalShaderVariant.bandIndexOf(
    _kind(groupTints: groupTints),
    _colorModelFamily,
    shape: geometry is ComputedGeometry,
    aberrates: _aberrates,
    under: under,
  );

  int _variant(
    GlassGeometry geometry, {
    bool band = false,
    bool bandUnder = false,
    bool groupTints = false,
  }) {
    if (band) {
      final index = _bandVariant(
        geometry,
        groupTints: groupTints,
        under: bandUnder,
      );
      assert(index != null, 'Glass joined a band it has no shader to draw.');
      if (index != null) return index;
    }
    return FinalShaderVariant.indexOf(
      _kind(groupTints: groupTints),
      _colorModelFamily,
      shape: geometry is ComputedGeometry,
      aberrates: _aberrates,
    );
  }

  bool get _aberrates => settings.lens.drawnAberration != 0;

  /// The shader the backdrop filter draws with.
  @visibleForTesting
  FragmentShader get debugBackdropShader =>
      finalShaders[debugBackdropDraw.variant];

  // Whether the glass blurs what it shows anywhere.
  bool get _blurs => settings.blurBy.blursWearing(_blurModel);

  // The color model whose blur the glass takes: its own, or its first
  // shape's.
  WornColorModel get _blurModel => _appearances.shaded.first.colorModel;

  // The rim the glass's direct models light: the first one's among its
  // shapes, which the face holds for all of them.
  DirectRim get _rim {
    for (final appearance in _appearances.shaded) {
      if (appearance.colorModel case WornDirect(:final rim)) return rim;
    }
    return DirectRim.none;
  }

  /// The color models the layer shades: the direct model alone, one iOS
  /// 27 model in the first slot, or any.
  FinalShaderModels get _colorModelFamily =>
      colorModelFamily(_appearances.shaded);

  final FlutterGpuGeometryRenderer _gpuGeometryRenderer;

  /// The renderer that draws the layer's geometry.
  @visibleForTesting
  FlutterGpuGeometryRenderer get gpuGeometryRenderer => _gpuGeometryRenderer;

  // MARK: Shader inputs

  late ShapeAppearances _appearances = ShapeAppearances.of(
    const [],
    defaultWornByNone,
  );

  /// Whether the shapes' appearances differ, so the atlas carries their
  /// looks.
  @visibleForTesting
  bool get debugUsesShapeAppearances => _appearances is! OneAppearance;

  /// The looks beside the atlas, where the shapes' appearances differ.
  @visibleForTesting
  List<ui.Image> get debugLookImages => switch (debugGeometry) {
    AtlasGeometry(:final lease) => lease.looks,
    _ => const [],
  };

  // The material the glass draws with, made again after its inputs change.
  GlassFace? _face;
  GlassFace? _fadedFace;

  void _shadingChanged() {
    _face = null;
    _fadedFace = null;
    _heldGlows = null;
  }

  GlassFace get _glassFace {
    if (_face case final face?) return face;
    final appearance = _appearances.face;
    final slots = colorModelSlots(_appearances.all, defaultWornByNone);
    return _face = GlassFace.of(
      settings: settings,
      appearance: appearance,
      colorModels: slots,
      devicePixelRatio: devicePixelRatio,
      blurs: _blurs,
      rim: _rim,
      edges: _recipeEdges,
    );
  }

  static void _keepsRetainedEffect(PaintingContext _, Offset _) {}

  double _blurSigmaForCurrentShapes() {
    final model = _blurModel;
    final inputs = (
      settings,
      devicePixelRatio,
      frameShapes.wornShortSide,
      model,
    );
    if (inputs == _heldBlurInputs) return _heldBlurSigma;
    _heldBlurInputs = inputs;
    return _heldBlurSigma = settings.blurBy.blurSigmaAt(
      model,
      devicePixelRatio,
      shapeShortSide: frameShapes.wornShortSide,
    );
  }

  (GlassOptics, double, double, WornColorModel)? _heldBlurInputs;
  double _heldBlurSigma = 0;

  /// The color of a [LiquidGlassBackdrop.solid], or null to read the
  /// backdrop; only an opaque color is painted over.
  Color? get solidBackdrop => _solidBackdrop;
  Color? _solidBackdrop;
  set solidBackdrop(Color? value) {
    if (_solidBackdrop == value) return;
    _solidBackdrop = value;
    markNeedsPaint();
  }

  bool get _drawsOverSolid => (_solidBackdrop?.a ?? 0) == 1;

  /// The backdrop of the nearest [BackdropGroup]: glass that reads its
  /// backdrop with no frame's plan to group the read, as where glass reads
  /// no copies, shares it with every other read of the group.
  ///
  /// A group captures its backdrop once, at its first read, so glass of the
  /// group does not show what is painted after that read, other glass of the
  /// group included.
  BackdropKey? get backdropGroup => _backdropGroup;
  BackdropKey? _backdropGroup;
  set backdropGroup(BackdropKey? value) {
    if (_backdropGroup == value) return;
    _backdropGroup = value;
    if (!plannerReadsCopies) markNeedsPaint();
  }

  @override
  @protected
  bool get readsInSlot => plannerReadsCopies;

  @override
  void glowChanged() {
    _heldGlows = null;
    if (!_refreshRetainedFilter() || !_refreshGlows()) markNeedsPaint();
  }

  @override
  void onFrameGeometryCommitted() => _heldGlows = null;

  // The glows of the frame's glowing shapes in paint order: the first the
  // final shader lights, the rest painted over the glass.
  ({DrawnGlows inShader, List<FrameShape> painted})? _heldGlows;

  ({DrawnGlows inShader, List<FrameShape> painted}) get _glows =>
      _heldGlows ??= _splitGlows();

  ({DrawnGlows inShader, List<FrameShape> painted}) _splitGlows() {
    final lit = [
      for (final drawn in frameShapes.drawn)
        if (drawn.glow != null) drawn,
    ];
    if (lit.isEmpty) return (inShader: DrawnGlows.none, painted: const []);
    final slots = min(_glowSlots, lit.length);
    return (
      inShader: DrawnGlows.of([
        for (final drawn in lit.take(slots))
          (
            glow: drawn.glow!,
            toLayer: drawn.toLayer,
            size: drawn.shape.renderObject.paintSize,
            outline: drawn.shape.shape,
            visibility: drawn.shape.appearance.visibility,
          ),
      ], devicePixelRatio: devicePixelRatio),
      painted: lit.sublist(slots),
    );
  }

  // How many glowing shapes the final shader lights: as many as every
  // variant that may draw the glass has slots for, beside a band where it
  // blurs nothing, and from a shared atlas where it may share a read.
  int get _glowSlots {
    if (!debugGlassGlowsInShader) return 0;
    final geometry = _geometry ?? AtlasGeometry.none;
    final shared = AtlasGeometry.none;
    final banded = plannerReadsCopies && !_blurs;
    final joins = plannerReadsCopies && _maySharePlannedRead;
    var slots = FinalShaderVariant.all[_variant(geometry)].glowSlots;
    for (final variant in [
      if (banded) ...[
        _bandVariant(geometry),
        _bandVariant(geometry, under: true),
      ],
      if (joins) ...[
        _variant(shared),
        _variant(shared, groupTints: true),
        if (banded) ...[
          _bandVariant(shared),
          _bandVariant(shared, under: true),
        ],
      ],
    ]) {
      if (variant != null) {
        slots = min(slots, FinalShaderVariant.all[variant].glowSlots);
      }
    }
    return slots;
  }

  // Whether nothing of the glass's own keeps it out of a read other glass
  // shares, as the noJoin of its plan site has it.
  bool get _maySharePlannedRead =>
      field == null &&
      _appearances is OneAppearance &&
      settings.lens.drawnShrink == 0 &&
      settings.lens.drawnPull == 0 &&
      !_aberrates;

  /// Hands the final pass's current uniforms to the retained filter layer
  /// and schedules a frame to composite it; false when there is no
  /// retained pass to update, so the layer has to paint.
  bool _refreshRetainedFilter() {
    if (!attached || drawableEmpty || !hasReusableGeometry) return false;
    if (readsBackdrop) {
      if (!_rebindsBackdropFilter) return false;
      _bindFilter();
    } else if (!_rig.hasSlot) {
      return false;
    }
    SchedulerBinding.instance.ensureVisualUpdate();
    return true;
  }

  // The glows past the final shader's slots, painted over the glass and
  // under its content.
  final _glowsPicture = LayerHandle<PictureLayer>();
  Offset _glowsOffset = Offset.zero;

  /// The picture of the glows the final shader does not light, if any.
  @visibleForTesting
  PictureLayer? get debugGlowsPicture => _glowsPicture.layer;

  void _paintGlows(PaintingContext context, Offset offset) {
    _glowsOffset = offset;
    final layer = _glowsPicture.layer = _recordGlows(null);
    if (layer != null) context.addLayer(layer);
  }

  PictureLayer? _recordGlows(PictureLayer? layer) {
    final painted = _glows.painted;
    if (painted.isEmpty) return null;
    final recorder = ui.PictureRecorder();
    paintShapeGlows(
      Canvas(recorder),
      painted,
      _glowsOffset,
      body: field?.edge,
    );
    return (layer ?? PictureLayer(effectPaintBounds.shift(_glowsOffset)))
      ..picture = recorder.endRecording();
  }

  /// Draws the painted glows anew into the picture the layer last painted
  /// and schedules a frame to composite it; false where the layer has to
  /// paint, as when a glow the shader has no slot for starts.
  bool _refreshGlows() {
    final layer = _glowsPicture.layer;
    if (layer == null) return _glows.painted.isEmpty;
    if (!layer.attached || drawableEmpty) return false;
    final next = _recordGlows(layer);
    if (next == null) {
      layer.remove();
      _glowsPicture.layer = null;
    }
    SchedulerBinding.instance.ensureVisualUpdate();
    return true;
  }

  @override
  void onFieldChanged() => needsGeometryUpdate = true;

  void _setShapeAppearances(List<WornAppearance> appearances) {
    final next = ShapeAppearances.of(appearances, defaultWornByNone);
    if (next == _appearances) return;
    _appearances = next;
    if (kDebugMode && overflowsColorModelSlots(next.all)) {
      _debugWarnLookLimitExceeded();
    }
    _materialChanged();
  }

  // MARK: Retained frame hooks

  /// Whether the committed shapes exist but none is drawn.
  bool get drawableEmpty =>
      frameShapes.geometries.isNotEmpty && frameShapes.drawn.isEmpty;

  /// True once geometry has been encoded, so ancestor motion can stay on the
  /// compositor without crossing this layer's repaint boundary.
  bool get hasReusableGeometry => _geometry != null;

  bool get _bindsBackdropFilter =>
      readsBackdrop && !drawableEmpty && hasReusableGeometry;

  bool get _rebindsBackdropFilter =>
      _bindsBackdropFilter && _rig.filterLayer != null;

  @override
  bool get encodesGeometry => true;

  @override
  void onSettingsChanged(GlassOptics old) => _materialChanged();

  @override
  void onAppearanceChanged() => _materialChanged();

  void _materialChanged() {
    _shadingChanged();
    if (_encodedNeed case final encoded? when !encoded.covers(_need)) {
      needsGeometryUpdate = true;
    }
  }

  GeometryNeed get _need => GeometryNeed.of(
    settings,
    devicePixelRatio: devicePixelRatio,
    rim: _rim,
    edges: _recipeEdges,
    interior: _blursByDepth,
  );

  // Whether the shader blurs a copy by how deep each pixel lies: a copy
  // carries the levels it blurs from, and dispersion reads the copy where
  // Impeller blurs it instead.
  bool get _blursByDepth =>
      plannerReadsCopies &&
      settings.lens.dispersion == 0 &&
      blurRecipes.blur.variesWithDepth;

  ({double inward, double outward}) get _recipeEdges => recipeEdges(
    drawnRecipes(_appearances.all, defaultWornByNone),
    settings.drawnSystem,
  );
  GeometryNeed? _encodedNeed;

  ({Object key, ({BlurRecipe blur, BlurFillRecipe fill}) recipes})?
  _heldBlurRecipes;

  @override
  void onDevicePixelRatioChanged() {
    _shadingChanged();
    needsGeometryUpdate = true;
  }

  GlassGeometry? _geometry;

  Tiling? _atlasToPlace;
  int _encodes = 0;

  void _placeAtlas() {
    final tiling = _atlasToPlace;
    if (tiling == null) return;
    _atlasToPlace = null;
    _geometry = AtlasGeometry(_gpuGeometryRenderer.renderAtlas(tiling));
  }

  /// How many times the glass's geometry was encoded, as an atlas or as one
  /// shape for the shader.
  @visibleForTesting
  int get debugEncodeCount => _encodes;

  Rect _bufferBounds = Rect.zero;
  Offset _materialCenter = Offset.zero;
  Size _materialSize = Size.zero;

  /// The page holding the glass's atlas, where its geometry is one.
  @visibleForTesting
  ui.Image? get debugPageImage => switch (debugGeometry) {
    AtlasGeometry(:final lease) => lease.image,
    _ => null,
  };

  /// The bounds of the last buffer it drew.
  @visibleForTesting
  Rect get debugBufferBounds => _bufferBounds;

  // Whether [_refreshRetainedGeometry] can take the shapes as they are now
  // in place of a paint: the retained frame has a clip and a filter to
  // re-sync or a slot the plan fills (the ask changes with what the glass
  // paints), or draws nothing, and the same structure. Topology changes need
  // normal painting to rebuild clip ancestry. It records nothing.
  bool get _refreshTakesFrame =>
      (_rig.filterLayer != null || _rig.hasSlot || drawableEmpty) &&
      _rig.hasClip &&
      (_geometry != null || drawableEmpty) &&
      frameState != GlassFrameState.idle &&
      !debugPaintLiquidGlassGeometry &&
      retainedStructureHolds();

  /// Re-encodes the committed shapes before the layer tree is built, without
  /// painting children; false when the frame needs a normal paint.
  bool _refreshRetainedGeometry() {
    if (!_refreshTakesFrame) return false;
    final candidate = <CommittedGeometry>[];
    final bounds = collectFrameGeometry(candidate);
    // Collecting sorts the shapes into paint order, which the question above
    // read as the link held it.
    if (bounds == null || !retainedStructureHolds()) return false;
    commitFrameGeometry(candidate);
    final materialBounds = _prepareGeometryAppearance(bounds);
    // A drawable-empty refresh encodes nothing; the committed list alone
    // is the compositor-translation poll's baseline.
    if (frameShapes.drawn.isNotEmpty) {
      if (!_reusesGeometry(bounds, marked: needsGeometryUpdate)) {
        _encodeGeometry(bounds);
      }
    }
    _markGeometryCurrent();
    recordGlassShadows(retainedPaintOffset);
    _syncMaterialFilter(materialBounds, retainedPaintOffset);
    syncAncestorClips();
    return true;
  }

  // Whether the shapes or what is encoded beside them changed since the
  // geometry was last encoded.
  bool get _geometryStale => needsGeometryUpdate || link.isDirty;

  // The one place both marks clear once the encoded geometry holds the
  // committed shapes; the shapes rebuild their caches before the link's mark
  // clears, as a rebuild marks it again.
  void _markGeometryCurrent() {
    needsGeometryUpdate = false;
    link
      ..updateAllGeometries(defaults)
      ..markClean();
  }

  // [marked] is [needsGeometryUpdate] as it stood before the frame cleared it.
  bool _reusesGeometry(Rect bounds, {required bool marked}) =>
      !marked && _geometry != null && _reuseUniformlyTranslatedGeometry(bounds);

  void _encodeGeometry(Rect bounds) {
    final result = _buildGeometry(frameShapes.drawn, bounds);
    _encodes++;
    _geometry = result.geometry;
    _bufferBounds = result.bufferBounds;
    _materialCenter = bounds.center;
    _materialSize = bounds.size;
    _rememberEncodedGeometry(bounds);
  }

  void _clearGeometry() {
    clearGlassShadows();
    // A page is drawn over only once nothing holds an atlas in it.
    _gpuGeometryRenderer.releaseAtlas();
    _geometry = null;
    _atlasToPlace = null;
    clearFrameInputs();
  }

  void _rememberEncodedGeometry(Rect bounds) {
    encodedGeometryBounds = bounds;
    rememberFrameInputs();
  }

  bool _reuseUniformlyTranslatedGeometry(Rect bounds) {
    final delta = encodedGeometryDelta(bounds);
    if (delta == null) return false;
    _bufferBounds = _bufferBounds.shift(delta);
    _materialCenter += delta;
    _encodedShift += delta;
    _rememberEncodedGeometry(bounds);
    return true;
  }

  // MARK: Painting

  @override
  void paintFrame(
    PaintingContext context,
    Offset offset,
    Rect? geometryBounds,
  ) {
    // Set again where the frame paints its material.
    _rig.releaseSlot();
    if (geometryBounds == null) {
      _clearGeometry();
      _releaseCompositorFilter();
      releaseRetainedEffectLayer();
      return;
    }
    final materialPaintBounds = _prepareGeometryAppearance(geometryBounds);
    if (frameState == GlassFrameState.idle) {
      updateIdleAncestorClips();
      _releaseCompositorFilter();
      paintRetainedEffect(context, offset, _keepsRetainedEffect);
      return;
    }
    if (_geometryStale || _geometry == null) {
      final marked = needsGeometryUpdate;
      _markGeometryCurrent();
      if (!_reusesGeometry(geometryBounds, marked: marked)) {
        _clearGeometry();
        _encodeGeometry(geometryBounds);
      }
    }
    // The geometry decides the variants and so the glows' slots.
    _heldGlows = null;

    paintRetainedEffect(context, offset, (effectContext, effectOffset) {
      if (debugPaintLiquidGlassGeometry) {
        _debugPaintGeometry(effectContext, effectOffset);
      } else if (_geometry != null) {
        _paintMaterialFilter(effectContext, effectOffset, materialPaintBounds);
        if (recordGlassShadows(effectOffset) case final shadows?) {
          effectContext.addLayer(shadows);
        }
        _paintGlows(effectContext, effectOffset);
      }
    });
  }

  Rect _prepareGeometryAppearance(Rect boundingBox) {
    final before = _appearances;
    _setShapeAppearances([
      for (final drawn in frameShapes.drawn) drawn.shape.appearance,
    ]);
    final now = _appearances;
    if ((now is! OneAppearance || _showUnalike(before.all)) &&
        (now.kind != before.kind || !listEquals(now.all, before.all))) {
      // The atlas pass writes the looks beside the geometry, and the lens of
      // a blend group, which follows how much its shapes show
      // (ShapeSet.lensOf).
      needsGeometryUpdate = true;
    }
    effectPaintBounds = expandEffectBounds(boundingBox);
    return boundingBox.inflate(materialOutset);
  }

  static bool _showUnalike(List<WornAppearance> appearances) => appearances.any(
    (appearance) => appearance.visibility != appearances.first.visibility,
  );

  GeometryBinding get _ownBinding {
    assert(
      _atlasToPlace == null,
      "A draw of the glass's own geometry comes after its atlas is placed.",
    );
    return _bindingOf(
      switch (_geometry) {
        null => AtlasGeometry.none,
        AtlasGeometry(:final lease) when _appearances is OneAppearance =>
          AtlasGeometry(lease.withoutLooks),
        final geometry => geometry,
      },
      bounds: _bufferBounds,
    );
  }

  GeometryBinding _bindingOf(GlassGeometry geometry, {required Rect bounds}) {
    final dpr = devicePixelRatio;
    final alongX = _materialSize.width >= _materialSize.height;
    final pull = settings.lens.drawnPull;
    final aberration = settings.lens.drawnAberration;
    final line =
        (_materialSize.longestSide - _materialSize.shortestSide) / 2 * dpr;
    return GeometryBinding(
      source: geometry,
      origin: bounds.topLeft * dpr,
      size: bounds.size * dpr,
      refractionHeight: settings.drawnRefractionHeight * dpr,
      fitsShape: settings.refractionFitsShape,
      materialCenter: _materialCenter * dpr,
      edge: pull == 0 && aberration == 0
          ? GeometryBinding.plainEdge
          : (
              pull: pull * dpr,
              pullDepth: settings.lens.pullDepth * dpr,
              // A square's line is a point, and either sign keeps it one.
              line: alongX ? line : -line,
              halfMinor: _materialSize.shortestSide / 2 * dpr,
              aberration: aberration * dpr,
              aberrationDepth: settings.lens.aberrationDepth * dpr,
            ),
    );
  }

  // MARK: Coordinate mapping

  /// The transform from the layer's coordinates to those its final shader draws
  /// in.
  Matrix4 get shaderCoordinateTransform => filterPassTransform(
    this,
    passOrigin: filterPassOrigin,
    translation: compositorTranslation,
  );

  MatteMapping _backdropMapping = MatteMapping.none;
  Rect? _backdropBounds;
  bool _mappingMoved = true;
  Object? _mappingInputs;

  /// Layer-local rect the native filter captures backdrop for, or `null`
  /// when it is unbounded. Refraction mirrors samples that would leave it:
  /// outside the clip the filter input is transparent.
  Rect? get backdropSampleBounds {
    final clip = _filterClip;
    if (clip == null) return null;
    final translation = compositorTranslation;
    // Unblurred, the filter input is the backdrop inside the filter's own
    // clip. With a blur pass, Impeller re-rasterizes the blurred input into
    // the filter's coverage, which every clip around the filter narrows: the
    // retained clips between this layer and its shapes, and the clips above
    // this layer up to its pass. The texture is transparent outside it.
    if (!_blurs) return clip;
    var captured = clip.shift(translation);
    final ancestorClips = [
      retainedClipBounds,
      localPaintClipAbove(this),
    ];
    for (final ancestorClip in ancestorClips) {
      if (ancestorClip != null) captured = captured.intersect(ancestorClip);
    }
    // Glass they leave nothing of shows only in an image of a layer below
    // them, as a page longer than the screen is saved, and they cut nothing
    // there.
    if (captured.isEmpty) return clip;
    return captured.shift(-translation);
  }

  bool _remap() {
    // Scaled to nothing, it draws nothing: the last mapping holds.
    final toGlass = Matrix4.tryInvert(shaderCoordinateTransform);
    if (toGlass == null) return false;
    final backdropBounds = backdropSampleBounds;
    final mapping = MatteMapping.of(
      toGlass,
      devicePixelRatio: devicePixelRatio,
      backdropBounds: backdropBounds,
    );
    final changed = mapping != _backdropMapping;
    _backdropMapping = mapping;
    _backdropBounds = backdropBounds;
    return changed;
  }

  // MARK: Native filter

  final _rig = BackdropRig();

  @override
  @protected
  BackdropRig get backdropRig => _rig;

  /// The backdrop filter layer it last drew through.
  @visibleForTesting
  BackdropFilterLayer? get debugBackdropFilterLayer => _rig.filterLayer;

  /// The layer-local clip of the native glass filter, without the exterior
  /// shadows.
  @visibleForTesting
  Rect? get debugFilterBounds => _filterClip;
  Rect? _filterMaterialBounds;
  Offset _filterPaintOffset = Offset.zero;

  // The native filter clip, kept on stable pixel buckets in the translated
  // frame so retained compositor motion does not resize its render target.
  Rect? get _filterClip {
    final bounds = _filterMaterialBounds;
    if (bounds == null) return null;
    final translation = compositorTranslation;
    return ViewPixels(
      devicePixelRatio,
    ).bucket(bounds.shift(translation)).shift(-translation);
  }

  GlassDraw get _backdropDraw => _backdropDrawOver(_ownBinding);

  GlassDraw _backdropDrawOver(GeometryBinding binding) =>
      drawOver(binding, mapping: _backdropMapping);

  (GlassDraw, double, ImageFilter)? _backdropFilter;

  void _bindFilter() {
    _placeAtlas();
    _rig.bindFilter(_backdropFilterNow());
    // Glass that no plan groups shares its own group's backdrop.
    if (!plannerReadsCopies) _rig.shareBackdrop(_backdropGroup);
  }

  ImageFilter _backdropFilterNow() {
    final draw = _backdropDraw;
    final sigma = _blurSigmaForCurrentShapes();
    if (_backdropFilter case (final held, final heldSigma, final filter)
        when heldSigma == sigma && held == draw) {
      return filter;
    }
    final filter = glassBackdropFilter(_shading.filter(draw), sigma);
    _backdropFilter = (draw, sigma, filter);
    return filter;
  }

  void _dropFilterCache() => _backdropFilter = null;

  // Shared by paint and the retained geometry refresh; it never paints
  // children.
  Rect _syncMaterialFilter(Rect materialBounds, Offset offset) {
    _filterMaterialBounds = materialBounds;
    _filterPaintOffset = offset;
    final filterBounds = _filterClip!;
    _rig.clipTo(filterBounds.shift(offset));
    if (drawableEmpty) {
      _rig.releaseFilter();
      _dropFilterCache();
    } else {
      _remap();
      // The layers around the pass it draws in are together after paint.
      _mappingMoved = true;
      if (_bindsBackdropFilter) _bindFilter();
    }
    return filterBounds;
  }

  void _paintMaterialFilter(
    PaintingContext context,
    Offset offset,
    Rect materialBounds,
  ) {
    if (!attached) return;
    if (_drawsOverSolid) {
      _placeShadows(under: false);
      _paintOverSolid(context, offset, materialBounds);
      return;
    }
    final filterBounds = _syncMaterialFilter(materialBounds, offset);
    final copies = readsInSlot && !drawableEmpty;
    if (!copies) _placeShadows(under: false);

    void paintBackdrop(PaintingContext context, Offset offset) {
      _rig.paintBackdrop(
        context,
        offset,
        bounds: filterBounds,
        drawsFilter: !drawableEmpty,
      );
    }

    _rig.paintBackdropRead(
      context,
      offset,
      slotFor: copies ? layer : null,
      backdrop: paintBackdrop,
    );
  }

  // Over a solid backdrop the glass is a rect painted with the final shader.
  // A paint's fragment coordinates are the logical canvas coordinates it is
  // recorded in: the layer's own shifted by [offset]. The matte is the
  // layer's own coordinates in device pixels, so neither the pass nor any
  // ancestor transform enters the mapping.
  void _paintOverSolid(
    PaintingContext context,
    Offset offset,
    Rect materialBounds,
  ) {
    _releaseCompositorFilter();
    _filterMaterialBounds = materialBounds;
    _filterPaintOffset = offset;
    if (drawableEmpty) return;
    final filterBounds = _filterClip!;
    final dpr = devicePixelRatio;
    final color = _solidBackdrop!.withValues(
      colorSpace: ColorSpace.extendedSRGB,
    );
    _placeAtlas();
    final backdrop = _backdropDraw;
    _shading.paintRect(
      context.canvas,
      filterBounds.shift(offset),
      backdrop.copyWith(
        mapping: MatteMapping((
          dpr,
          0,
          0,
          dpr,
          -offset.dx * dpr,
          -offset.dy * dpr,
        ), backdrop.mapping.backdropBounds),
        reading: SolidReading(
          color,
          Size(
            max(filterBounds.width * dpr, 1),
            max(filterBounds.height * dpr, 1),
          ),
        ),
      ),
    );
  }

  /// Drops the native backdrop filter and its clip.
  void _releaseCompositorFilter() {
    _rig.clear();
    _dropFilterCache();
  }

  // MARK: Compositing

  @override
  void onTransformChanged() {
    _mappingMoved = true;
    // Retained geometry follows the move in onPreparing.
    if (repaintsOnMove) GlassFrames.repaint(this);
  }

  // Glass with nothing to reuse repaints.
  @override
  bool get repaintsOnMove => !hasReusableGeometry && !hasReusableIdleContents;

  @override
  void onPreparing() => runCompositorPoll();

  // Nothing around it changed: what it read of its place holds.
  @override
  void onResting() {}

  // Glass with no slot bound its filter as it painted.
  @override
  void onReadingAlone() {
    if (!_rig.hasSlot) return;
    planned = SiteReads.backdrop;
    _placeShadows(under: false);
    if (_bindsBackdropFilter) _bindFilter();
    _rig.fillSlot(_rig.clip);
  }

  // A pass that changes size counts the frames it holds still in the poll. A
  // shape under the glass's own repaint boundary changes nothing around it.
  // Hidden glass paints nothing that clears either mark, and has nothing a
  // poll could move.
  @override
  bool get mayRest => frameState == GlassFrameState.idle || !_geometryStale;

  // How far the encoded shapes moved since their encode, uniformly.
  Offset _encodedShift = Offset.zero;

  // What the glass is, as its geometry was last encoded.
  ShapeCensus _encodedCensus = ShapeCensus.none;

  // Glass over its copy paints its silhouettes opaquely over the slot, so
  // its shadows lie under it in the slot, whole, rather than over it cut
  // outside the silhouettes: the cut is a stencil clip of the shadow
  // groups' bounds, the dearest part of drawing them. The copy is taken
  // under the glass's own layer, so it never holds them.
  void _placeShadows({required bool under}) {
    if (under == shadowsUnderGlass) return;
    shadowsUnderGlass = under;
    if (glassShadowPicture != null) recordGlassShadows(retainedPaintOffset);
  }

  @override
  void onCompositorTranslated(Offset translation) {
    // Nothing to map: a shape that appears repaints.
    if (frameShapes.geometries.isEmpty) return;
    // Glass with no filter or copy to draw reads no mapping: paint maps what it
    // draws.
    if (drawableEmpty || (!_rig.hasSlot && _rig.filterLayer == null)) {
      _mappingMoved = true;
      return;
    }
    // Chrome over a scroll keeps all of it, frame after frame. Glass that moved
    // maps whatever the rest holds, so it asks for none of it.
    final inputs = _mappingMoved
        ? null
        : (
            translation,
            _filterMaterialBounds,
            _filterPaintOffset,
            filterPassOrigin,
            _blurSigmaForCurrentShapes(),
            devicePixelRatio,
            retainedClipBounds,
            localPaintClipAbove(this),
          );
    if (inputs != null && inputs == _mappingInputs) return;
    _mappingMoved = false;
    _mappingInputs = inputs;
    final clip = _filterClip;
    if (clip != null && _rig.hasClip) {
      _rig.clipTo(clip.shift(_filterPaintOffset));
    }
    final remapped = _remap();
    if (remapped && _rebindsBackdropFilter) _bindFilter();
  }

  @override
  void onCompositorTranslationMissed() {
    // A pass-origin change (the opacity seed turning on, or an ancestor clip
    // moving with paint-only changes inside it) moves no tracked transform,
    // so the translation poll misses it. Where the filter cannot be rebound,
    // the retained refresh re-syncs it or the glass repaints.
    final remapped = _remap();
    if (remapped && _rebindsBackdropFilter) _bindFilter();
    if (_refreshRetainedGeometry()) return;
    // A frame late: the view's GlassFrames asked [paintsLate] before paint, and
    // marked this glass when it would come here. What it could not see
    // reaches here: a shape under a follower whose leader moved this frame,
    // as the leader's offset exists only after paint.
    GlassFrames.repaint(this);
  }

  // The poll after paint would miss and the refresh could not take it: a
  // mark now paints the glass in this frame.
  @override
  bool paintsLate() => compositorPollMisses && !_refreshTakesFrame;

  // The atlas texel for texel at the geometry buffer's corner.
  void _debugPaintGeometry(PaintingContext context, Offset offset) {
    if (debugPageImage case final atlas?) {
      context.canvas
        ..save()
        ..translate(
          offset.dx + _bufferBounds.left,
          offset.dy + _bufferBounds.top,
        )
        ..scale(1 / devicePixelRatio)
        ..drawImage(atlas, Offset.zero, Paint()..blendMode = BlendMode.src)
        ..restore();
    }
  }

  @override
  void dispose() {
    _glowsPicture.layer = null;
    _rig.clear();
    _clearGeometry();
    _gpuGeometryRenderer.dispose();
    for (final shader in finalShaders) {
      shader.dispose();
    }
    super.dispose();
  }

  // MARK: Geometry

  /// Whether its geometry changed since it last drew it.
  bool needsGeometryUpdate = true;

  // The shapes of the latest encode.
  ShapeSet _shapes = ShapeSet.empty;

  final _drift = TilingDrift();

  @override
  double get materialOutset => _need.contourOutset;

  ({GlassGeometry geometry, Rect bufferBounds}) _buildGeometry(
    List<FrameShape> drawn,
    Rect bounds,
  ) {
    final renderer = _gpuGeometryRenderer;
    final dpr = devicePixelRatio;
    final need = _encodedNeed = _need;
    final aaPadding = need.room;
    // The geometry buffer is in this layer's local coordinates. Ancestor
    // transforms are applied once by the compositor; baking them in would
    // apply scale and rotation twice.
    final paddedBounds = ViewPixels(dpr).bufferOf(bounds, aaPadding);
    if (paddedBounds.isEmpty) {
      throw StateError('Cannot render empty liquid-glass geometry.');
    }

    _encodedShift = Offset.zero;
    var shapes = ShapeSet.encode(
      drawn,
      devicePixelRatio: dpr,
      turnsToCenter: need.leans,
    );
    if (shapes.count == 0) {
      throw StateError('No invertible liquid-glass shapes to render.');
    }
    // A field takes its looks from one draw of shapes.
    if (_appearances is! OneAppearance && field != null) {
      final (drawn, dropped) = Tiling.oneDraw(shapes);
      if (dropped > 0) _debugWarnShapeLimitExceeded();
      shapes = drawn;
    }
    _shapes = shapes;
    final looks = switch (_appearances) {
      OneAppearance() => null,
      final differing => shapeLooks(
        shapes.appearances,
        colorModels: colorModelSlots(differing.all, defaultWornByNone),
        tintOnly: differing is TintedAppearances,
      ),
    };
    final census = _encodedCensus = ShapeCensus(
      shapes: shapes.count,
      field: field != null,
      looks: looks != null,
      leans: shapes.leans,
    );
    renderer.releaseAtlas();
    if (geometryKindOf([census]) is ComputedShape) {
      _atlasToPlace = null;
      _drift.reset();
      return (
        geometry: ComputedGeometry(
          ShapeSet.join([(shapes, -paddedBounds.topLeft * dpr)]),
        ),
        bufferBounds: ViewPixels(dpr).wholeSized(paddedBounds),
      );
    }
    // Shapes that drift keep the tiling of an earlier frame while each stays
    // within its slack, in that frame's buffer: only the pass runs again.
    final tiling = _drift.advance(
      shapes,
      bounds: bounds,
      padding: aaPadding,
      devicePixelRatio: dpr,
      field: field,
      reach: need.reach,
      looks: looks,
    );
    _atlasToPlace = tiling;
    if (tiling.droppedShapes > 0) _debugWarnShapeLimitExceeded();
    return (
      geometry: AtlasGeometry.none,
      bufferBounds: ViewPixels(dpr).wholeSized(_drift.bounds),
    );
  }
}

/// What a [RenderLiquidGlassLayer] drew, for the package's tests.
extension RenderLiquidGlassLayerDebug on RenderLiquidGlassLayer {
  /// What the backdrop filter draws, its atlas placed if no draw placed it.
  GlassDraw get debugBackdropDraw {
    _placeAtlas();
    return _backdropDraw;
  }

  /// Where the shader takes the glass's geometry from, its atlas placed if no
  /// draw placed it.
  GlassGeometry? get debugGeometry {
    _placeAtlas();
    return _geometry;
  }

  /// Where the atlas lies in [debugPageImage].
  AtlasPlace get debugAtlasPlace => switch (debugGeometry) {
    AtlasGeometry(:final lease) => lease.place,
    _ => AtlasLayout.unplaced,
  };

  /// The tiling of the latest atlas.
  Tiling? get debugTiling => _drift.tiling;
}

/// What the frame's composer reads of a [RenderLiquidGlassLayer] and does to
/// it, to draw the glass from copies. With the `@internal` members of
/// [LiquidGlassRenderObject] (what the plan has it read, its retained clip,
/// its compositor translation and its shadows) and
/// [TransformTrackingRenderObjectMixin.attachment], it is the whole seam
/// between the glass and the composer's side of it.
@internal
extension ComposedGlassLayer on RenderLiquidGlassLayer {
  /// How the glass reads its backdrop.
  BackdropRig get rig => _rig;

  /// The material's bounds the filter was last painted for, in the glass's
  /// coordinates, or null before the first paint.
  Rect? get filterMaterialBounds => _filterMaterialBounds;

  /// The material's bounds shape by shape, in the glass's coordinates, where
  /// its shapes lie apart ([FrameShapes.parts]), or none where they do not
  /// or a field draws them.
  Iterable<Rect> get materialParts {
    if (field != null) return const [];
    final parts = frameShapes.parts;
    if (parts.length < 2) return const [];
    return parts.map((part) => part.inflate(materialOutset));
  }

  /// The clip of the glass's filter in its own coordinates: its material
  /// bounds kept on stable pixel buckets where the compositor has moved it.
  Rect? get filterClip => _filterClip;

  /// Where the filter was last painted, from the glass's layer.
  Offset get filterPaintOffset => _filterPaintOffset;

  /// The bounds the backdrop filter samples, in the glass's coordinates.
  Rect? get backdropBounds => _backdropBounds;

  /// How far the encoded shapes moved since their encode.
  Offset get encodedShift => _encodedShift;

  /// The shapes of the latest encode.
  ShapeSet get shapes => _shapes;

  /// What the glass's geometry has to hold.
  GeometryNeed get need => _need;

  /// What the glass is, as its geometry was last encoded.
  ShapeCensus get census =>
      _geometry == null ? ShapeCensus.none : _encodedCensus;

  /// Where the shader takes the glass's geometry from.
  GlassGeometry? get geometry => _geometry;

  /// Places the glass's atlas on its page, if it has one.
  void placeAtlas() => _placeAtlas();

  /// Equal while the glass paints the same wherever it lies: an atlas stands
  /// as the encode that placed it, so asking draws none.
  Object get paints => switch (_geometry) {
    AtlasGeometry() => (
      _paintsOver(_bindingOf(AtlasGeometry.none, bounds: _bufferBounds)),
      _encodes,
    ),
    _ => _paintsOver(_ownBinding),
  };

  GlassDraw _paintsOver(GeometryBinding binding) =>
      drawOver(binding, mapping: _backdropMapping.anywhere);

  /// The sigma the glass's backdrop read blurs by, in logical pixels.
  double get blurSigma => _blurSigmaForCurrentShapes();

  /// The color model whose blur the glass takes.
  WornColorModel get blurModel => _blurModel;

  /// The shorter side of the glass's smallest shape.
  double get shapeShortSide => frameShapes.wornShortSide;

  /// What the glass blurs a copy it reads by and mixes into it, in iOS's
  /// units of blur: its recipe's ([BlurRecipe], [BlurFillRecipe]), worn at
  /// the size of its smallest shape as its fitted blur is. A blur the
  /// settings give blurs all over, as Impeller's blur asked for it does, and
  /// mixes nothing in.
  ({BlurRecipe blur, BlurFillRecipe fill}) get blurRecipes {
    final look = settings.blur == null ? _blurLook : null;
    final system = settings.drawnSystem;
    final key = (settings, look, system);
    final held = _heldBlurRecipes;
    if (held != null && held.key == key) return held.recipes;
    final recipes = switch (look) {
      null => (
        blur: BlurRecipe(
          radius: max(settings.blur ?? 0, 0) * ImpellerBlur.deliveredFraction,
          unit: 1,
          stops: _flatBlur,
        ),
        fill: BlurFillRecipe.none,
      ),
      final look => () {
        final recipe = recipeOf(look, system);
        return (blur: recipe.blur, fill: recipe.blurFill);
      }(),
    };
    _heldBlurRecipes = (key: key, recipes: recipes);
    return recipes;
  }

  static const _flatBlur = [
    (depth: 0.0, strength: 1.0),
    (depth: 0.0, strength: 1.0),
    (depth: 0.0, strength: 1.0),
    (depth: 0.0, strength: 1.0),
  ];

  // The look whose recipe the glass blurs by (WornColorModel.blursAs), at
  // the size of its smallest shape as it is, not as the look wears it: the
  // recipe's capture margin follows the side itself.
  WornLook get _blurLook {
    final model = _blurModel;
    return (
      look: blurLookOf(model.blursAs),
      side: shapeShortSide,
      greyTint: switch (model) {
        WornRecipe(:final look) => look.greyTint,
        WornDirect() => false,
      },
    );
  }

  /// Whether the glass parts colors at its rim.
  bool get aberrates => _aberrates;

  /// The appearances of the glass's shapes.
  ShapeAppearances get appearances => _appearances;

  /// The final shader variant that draws the glass's own geometry beside a
  /// band, or null where none does.
  int? get bandVariant => _bandVariant(_geometry ?? AtlasGeometry.none);

  /// The glass's own geometry, bound for the final shader.
  GeometryBinding get ownBinding => _ownBinding;

  /// [geometry] over [bounds], bound for the final shader.
  GeometryBinding bindingOf(GlassGeometry geometry, {required Rect bounds}) =>
      _bindingOf(geometry, bounds: bounds);

  /// The glows of its shapes the final shader lights, in its own matte.
  DrawnGlows get glows => _glows.inShader;

  /// The glass drawn over [binding], its fragments taken into the matte by
  /// [mapping], over what [reading] reads: beside [band] where it joins one,
  /// and over it where [bandUnder], in its material faded by its alpha where
  /// [faded] (over a copy it blurs or fills), with the tints a shared atlas
  /// holds where [groupTints], and lighting [glows], its own where none are
  /// given.
  GlassDraw drawOver(
    GeometryBinding binding, {
    required MatteMapping mapping,
    GlassReading reading = const BackdropReading(),
    BandUniforms? band,
    bool bandUnder = false,
    bool faded = false,
    bool groupTints = false,
    DrawnGlows? glows,
  }) {
    final variant = _variant(
      binding.source,
      band: band != null,
      bandUnder: bandUnder,
      groupTints: groupTints,
    );
    return GlassDraw(
      variant: variant,
      face: faded ? (_fadedFace ??= _glassFace.fadedByAlpha) : _glassFace,
      geometry: binding,
      mapping: mapping,
      reading: reading,
      band: FinalShaderVariant.all[variant].band ? band : null,
      glows: glows ?? _glows.inShader,
    );
  }

  /// The final shaders the glass draws with.
  GlassShading get shading => _shading;

  /// A new geometry renderer, which its caller owns.
  FlutterGpuGeometryRenderer newGeometryRenderer() => _glass.geometryRenderer();

  /// Records the shadows whole under the glass, or cut outside it.
  void placeShadows({required bool under}) => _placeShadows(under: under);

  /// Whether the glass binds a backdrop filter.
  bool get bindsBackdropFilter => _bindsBackdropFilter;

  /// Hands the glass's filter to its backdrop filter layer, mapped to the
  /// pass the plan has it draw in.
  void bindFilter() {
    _remap();
    _bindFilter();
  }
}
