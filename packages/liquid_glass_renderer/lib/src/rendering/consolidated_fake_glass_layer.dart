import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_rig.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_color.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_field_image.dart';
import 'package:liquid_glass_renderer/src/rendering/frame_shapes.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_glow.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/rendering/paint_fake_glass_surface.dart';
import 'package:liquid_glass_renderer/src/rendering/recording_shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/render_liquid_glass_geometry.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';

/// The fake glass layer: paints a clipped backdrop blur plus the surface
/// shader for the shared shape geometry, or for the one body its field
/// describes. Where the frame's composer is installed and can, the shared
/// blur is drawn over a copy of what lies under the glass instead of reading
/// the backdrop (see [BackdropRig]). NEAR: over a copy, a blur that Impeller
/// downsamples takes other taps than over the whole backdrop, at most 20
/// channel levels apart in the host test of white text under 6 px of frost
/// and 24 at the edges of buttons over photos on the Pixel 6a; at 2 px the
/// two do not differ.
class RenderConsolidatedFakeGlassLayer extends LiquidGlassRenderObject
    with TransformTrackingRenderObjectMixin {
  /// Creates a fake glass layer that draws the shapes [link] gathers.
  RenderConsolidatedFakeGlassLayer({
    required super.devicePixelRatio,
    required super.link,
    required super.settings,
    required super.defaultAppearance,
    super.defaultShadows,
  });

  @override
  ImageFilter? get filterOverPaint => blurFilter;

  /// The surface shader its first shape drew with.
  @visibleForTesting
  FragmentShader? get debugSurfaceShader => _surfaceShaders.debugFirst;

  late final _surfaceShaders = RecordingShaders(
    ShaderProgram.fakeGlassSurface,
    onLoaded: () {
      if (attached) markNeedsPaint();
    },
  );
  late final _fieldShaders = RecordingShaders(
    ShaderProgram.fakeGlassFieldSurface,
    onLoaded: () {
      if (attached && field != null) markNeedsPaint();
    },
  );
  final _fieldImage = FakeGlassFieldImage();

  /// Capture shared by this layer's own backdrop reads. Without it, a
  /// separately served shape would sample the shared filter's output in
  /// overlapping pixels and compound both transfers; sharing one capture
  /// also collapses their backdrop readbacks into one.
  final _backdropKey = BackdropKey();

  /// The read under the shared union clip.
  late final _sharedRig = _rig();

  FakeBackdropRig _rig() => FakeBackdropRig(key: _backdropKey);

  @override
  @protected
  BackdropRig get backdropRig => _sharedRig;

  final _retainedFrameSlot = LayerHandle<ContainerLayer>();

  /// Backdrop reads of their own for bodies the shared union clip cannot
  /// serve: bodies that are fading (0 < visibility < 1) or whose appearance
  /// needs a different backdrop transfer than the layer's. They sit between
  /// the shared opaque-shape filter and the surfaces so a fading shape keeps
  /// its own clipped backdrop filter.
  final Map<LiquidGlassShapeRenderObject, FakeBackdropRig> _separateRigs = {};
  LiquidGlassFilterEffect? _cachedFilter;
  double? _cachedFilterSigma;
  FakeGlassTransfer? _cachedFilterTransfer;

  // The color model of the shared filter: the layer's own as its smallest
  // visible shape wears it, so the shapes of that size share the filter.
  late WornColorModel _sharedModel;
  FakeGlassTransfer? _sharedTransfer;

  Path? _cachedClipPath;
  Rect? _cachedClipBounds;
  List<_BackdropClass> _cachedClipClasses = const [];

  @override
  @protected
  bool get readsInSlot => _sharedFilterMayReadCopy;

  bool get _sharedFilterMayReadCopy =>
      plannerReadsCopies &&
      !_cachedClipClasses.contains(_BackdropClass.separate);

  bool _sharesLayerBackdrop(WornAppearance appearance) =>
      fakeGlassTransfer(_look, appearance.colorModel) == _sharedTransfer;

  /// The backdrop filter layer it last drew through.
  @visibleForTesting
  BackdropFilterLayer? get debugBackdropFilterLayer => _sharedRig.filterLayer;

  /// The retained per-shape clipped backdrop filters.
  @visibleForTesting
  Iterable<BackdropFilterLayer> get debugSeparateBackdropLayers =>
      _separateRigs.values.map((rig) => rig.filterLayer).nonNulls;

  /// The frost of the shared filter it last painted, if that filter frosts.
  @visibleForTesting
  LiquidGlassFrostFilterEffect? get debugSharedFrost =>
      _sharedRig.painted?.filter.frost;

  /// The frosts of the per-shape filters it last painted, one per filter.
  @visibleForTesting
  Iterable<LiquidGlassFrostFilterEffect?> get debugSeparateFrosts => [
    for (final rig in _separateRigs.values)
      if (rig.painted case final painted?) painted.filter.frost,
  ];

  /// The bounds of the clip it last drew its backdrop in.
  @visibleForTesting
  Rect? get debugClipBounds => _cachedClipBounds;

  /// The clip path it last drew its backdrop in.
  @visibleForTesting
  Path? get debugClipPath => _cachedClipPath;

  // The fake effect paints its shapes straight from their geometry, so a
  // fully hidden frame retains nothing that must stay compositor-only.
  @override
  bool get encodesGeometry => false;

  @override
  double get materialOutset => frameShapes.drawn.fold(
    0,
    (most, drawn) => math.max(
      most,
      fakeGlassSurfaceOutset(_look, drawn.shape.appearance.colorModel),
    ),
  );

  late FakeGlassLook _look = FakeGlassLook.of(settings);

  LiquidGlassFilterEffect? _sharedBackdropFilter(double shortSide) {
    // Keyed on the blur sigma the short side turns into, not on the short
    // side: an animated scale changes it every frame, but the filter only
    // when the sigma does, and a new filter object is a new backdrop saveLayer
    // paint.
    final sigma = _look.blurBy.blurSigmaAt(
      _sharedModel,
      devicePixelRatio,
      shapeShortSide: shortSide,
    );
    if (_cachedFilterSigma == sigma &&
        _cachedFilterTransfer == _sharedTransfer) {
      return _cachedFilter;
    }
    // Every shape the shared clip covers is fully visible, so the shared
    // transfer always applies at full strength.
    final filter = fakeGlassBackdropFilter(
      _look,
      WornAppearance(
        tint: defaultAppearance.tint,
        visibility: 1,
        colorModel: _sharedModel,
      ),
      devicePixelRatio: devicePixelRatio,
      shapeShortSide: shortSide,
    );
    _cachedFilter = filter;
    _cachedFilterSigma = sigma;
    _cachedFilterTransfer = _sharedTransfer;
    return filter;
  }

  @override
  bool drawsAlike(GlassOptics a, GlassOptics b) =>
      FakeGlassLook.of(a) == FakeGlassLook.of(b);

  @override
  void onSettingsChanged(GlassOptics old) {
    _look = FakeGlassLook.of(settings);
  }

  @override
  void onFieldChanged() => _clearClipCache();

  @override
  void paintFrame(
    PaintingContext context,
    Offset offset,
    Rect? geometryBounds,
  ) {
    context.pushLayer(
      _retainedFrameSlot.layer ??= ContainerLayer(),
      _paintFrame,
      offset,
    );
  }

  void _paintFrame(PaintingContext context, Offset offset) {
    if (frameShapes.geometries.isEmpty) {
      effectPaintBounds = Offset.zero & size;
      _clearClipCache();
      clearFrameInputs();
      _releaseLayers();
      return;
    }

    final shortSide = frameShapes.wornShortSide;
    _sharedModel = defaultAppearance.colorModel.wornAt(shortSide);
    _sharedTransfer = fakeGlassTransfer(_look, _sharedModel);
    final classes = [
      for (final body in _bodies) _backdropClass(body.shape.appearance),
    ];
    if (!encodedInputsMatch(frameShapes.geometries) ||
        !listEquals(_cachedClipClasses, classes)) {
      final field = this.field;
      Rect? rebuiltBounds;
      final rebuiltPath = field?.edge ?? Path();
      for (final (i, drawn) in frameShapes.drawn.indexed) {
        final shape = drawn.shape;
        final shapeBounds = Offset.zero & shape.renderObject.paintSize;
        final transformedBounds = MatrixUtils.transformRect(
          drawn.toLayer,
          shapeBounds,
        );
        rebuiltBounds =
            rebuiltBounds?.expandToInclude(transformedBounds) ??
            transformedBounds;
        if (field == null && classes[i] == .shared) {
          rebuiltPath.addPath(
            shape.shape.getOuterPath(shapeBounds),
            Offset.zero,
            matrix4: drawn.toLayer.storage,
          );
        }
      }
      _cachedClipPath = rebuiltPath;
      _cachedClipBounds = rebuiltBounds;
      _cachedClipClasses = classes;
      rememberFrameInputs();
    }
    final bounds = _cachedClipBounds;
    if (bounds == null) {
      effectPaintBounds = Offset.zero & size;
      _releaseLayers();
      return;
    }
    final clipPath = _cachedClipPath!;

    effectPaintBounds = expandEffectBounds(bounds);
    paintRetainedEffect(context, offset, (effectContext, effectOffset) {
      if (recordGlassShadows(effectOffset) case final shadows?) {
        effectContext.addLayer(shadows);
      }

      final sharedFilter = _cachedClipClasses.contains(_BackdropClass.shared)
          ? _sharedBackdropFilter(shortSide)
          : null;
      if (sharedFilter != null) {
        _sharedRig.paint(
          effectContext,
          effectOffset,
          effect: sharedFilter,
          bounds: bounds,
          outline: clipPath,
          slotFor: _sharedFilterMayReadCopy ? layer : null,
        );
      } else {
        _sharedRig.clear();
      }
      _paintSeparateBackdrops(effectContext, effectOffset, shortSide);
      _paintSurfaces(effectContext.canvas, effectOffset);
    });
  }

  void _paintSurfaces(Canvas canvas, Offset offset) {
    if (field case final field?) {
      _paintFieldBody(canvas, offset, field);
      return;
    }
    _surfaceShaders.begin();
    for (final drawn in frameShapes.drawn) {
      final shape = drawn.shape;
      paintShapeGlows(canvas, [drawn], offset);
      canvas
        ..save()
        ..translate(offset.dx, offset.dy)
        ..transform(drawn.toLayer.storage);
      final size = shape.renderObject.paintSize;
      paintFakeGlassSurfaceWithLight(
        canvas,
        shaders: _surfaceShaders,
        size: size,
        shape: shape.shape,
        look: _look,
        appearance: shape.appearance,
        devicePixelRatio: devicePixelRatio,
      );
      canvas.restore();
    }
  }

  Iterable<FrameShape> get _bodies =>
      field == null ? frameShapes.drawn : frameShapes.drawn.take(1);

  void _paintFieldBody(Canvas canvas, Offset offset, LiquidGlassField field) {
    canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    for (final lit in frameShapes.drawn) {
      final glow = lit.glow;
      if (glow == null) continue;
      canvas
        ..save()
        ..clipPath(field.edge)
        ..transform(lit.toLayer.storage);
      paintGlassGlow(canvas, glow, visibility: lit.shape.appearance.visibility);
      canvas.restore();
    }
    _fieldShaders.begin();
    paintFakeGlassFieldBody(
      canvas,
      shaders: _fieldShaders,
      nodes: _fieldImage.of(field),
      field: field,
      look: _look,
      appearance: _bodies.first.shape.appearance,
      devicePixelRatio: devicePixelRatio,
    );
    canvas.restore();
  }

  /// Paints a clipped backdrop filter of its own for each separately served
  /// body.
  void _paintSeparateBackdrops(
    PaintingContext context,
    Offset offset,
    double shortSide,
  ) {
    final active = <LiquidGlassShapeRenderObject>{};
    final field = this.field;
    for (final (i, drawn) in _bodies.indexed) {
      if (_cachedClipClasses[i] != .separate) continue;
      final shape = drawn.shape;
      final filter = fakeGlassBackdropFilter(
        _look,
        shape.appearance,
        devicePixelRatio: devicePixelRatio,
        shapeShortSide: shortSide,
      );
      if (filter == null) continue;
      final renderObject = shape.renderObject;
      active.add(renderObject);
      final rig = _separateRigs.putIfAbsent(renderObject, _rig);
      final shapeToLayer = drawn.toLayer;
      final shapeBounds = Offset.zero & renderObject.paintSize;
      final outline =
          field?.edge ??
          shape.shape.getOuterPath(shapeBounds).transform(shapeToLayer.storage);
      rig.paint(
        context,
        offset,
        effect: filter,
        bounds: field == null
            ? MatrixUtils.transformRect(shapeToLayer, shapeBounds)
            : outline.getBounds(),
        outline: outline,
      );
    }
    for (final renderObject in _separateRigs.keys.toList()) {
      if (active.contains(renderObject)) continue;
      _separateRigs.remove(renderObject)!.clear();
    }
  }

  _BackdropClass _backdropClass(WornAppearance appearance) =>
      appearance.visibility >= 1 && _sharesLayerBackdrop(appearance)
      ? .shared
      : .separate;

  void _clearClipCache() {
    _cachedClipPath = null;
    _cachedClipBounds = null;
    _cachedClipClasses = const [];
  }

  @override
  void onTransformChanged() {
    // The clip, backdrop filter, and analytic surface are local to this layer
    // and therefore move with the retained ancestor tree without repainting.
  }

  @override
  void onPreparing() {
    runCompositorPoll();
  }

  @override
  void onReadingAlone() => _sharedRig.fillSlot(_sharedRig.clip);

  @override
  void onCompositorTranslationMissed() => _refreshRetainedFrame();

  // Paint is over for this frame: draws the retained slot again in place.
  void _refreshRetainedFrame() {
    final slot = _retainedFrameSlot.layer;
    assert(
      slot != null,
      'Every paint makes the retained slot and only dispose drops it, and a '
      'site is asked only after it painted.',
    );
    GlassFrames.trackedPainted(owner!);
    prepareFrameGeometry();
    slot!.removeAllChildren();
    final context = PaintingContext(
      slot,
      paintBounds.shift(retainedPaintOffset),
    );
    _paintFrame(context, retainedPaintOffset);
  }

  void _releaseLayers() {
    _sharedRig.clear();
    for (final rig in _separateRigs.values) {
      rig.clear();
    }
    _separateRigs.clear();
    releaseRetainedEffectLayer();
  }

  @override
  void dispose() {
    _retainedFrameSlot.layer = null;
    _releaseLayers();
    _surfaceShaders.dispose();
    _fieldShaders.dispose();
    _fieldImage.dispose();
    super.dispose();
  }
}

enum _BackdropClass {
  /// Fading, or a backdrop transfer other than the layer's: a clipped
  /// backdrop pass of its own.
  separate,

  /// Fully visible and covered by the shared union clip.
  shared,
}

/// What the frame's composer reads of a [RenderConsolidatedFakeGlassLayer]
/// and does to it, to draw its shared filter from an image of a copy.
@internal
extension ComposedFakeGlassLayer on RenderConsolidatedFakeGlassLayer {
  /// The rig the shapes that share one filter read their backdrop through.
  FakeBackdropRig get sharedRig => _sharedRig;
}
