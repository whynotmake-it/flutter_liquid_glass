import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/raw_shape_frame.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_place.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_blend_group.dart';
import 'package:liquid_glass_renderer/src/rendering/live_paint_size.dart';
import 'package:liquid_glass_renderer/src/rendering/render_liquid_glass_geometry.dart';

/// One glass shape: it registers its geometry with its layer, or with the blend
/// group it joins, and holds its child.
class RenderLiquidGlass extends RenderLiquidGlassGeometry
    with LiquidGlassShapeRenderObject, LivePaintSize {
  /// Creates the render object of one glass shape.
  RenderLiquidGlass({
    required this._shape,
    required this._shadows,
    required this._appearance,
    required this._tint,
    required this._visibility,
    required super.devicePixelRatio,
    required DrawnPlace place,
  }) : _place = place,
       super(
         renderLink: switch (place) {
           OnLayer(:final link) => link,
           InGroup() => null,
         },
       );

  GlassAppearance? _appearance;
  Color? _tint;
  double _visibility;
  WornAppearance? _worn;
  Size? _wornAt;
  GlassAppearance? _wornOver;

  /// The appearance it was given, or null where it wears its layer's
  /// default.
  GlassAppearance? get appearance => _appearance;
  set appearance(GlassAppearance? value) {
    if (_appearance == value) return;
    _appearance = value;
    _lookChanged();
  }

  /// The tint it wears over its [appearance] or its layer's, or null for
  /// that appearance's own.
  Color? get tint => _tint;
  set tint(Color? value) {
    if (_tint == value) return;
    _tint = value;
    _lookChanged();
  }

  /// What the visibility around it and its frame's multiply its
  /// appearance's by.
  double get visibility => _visibility;
  set visibility(double value) {
    if (_visibility == value) return;
    _visibility = value;
    _lookChanged();
  }

  void _lookChanged() {
    _worn = null;
    // The owning layer draws its atlas again only when its shapes' looks
    // differ.
    _shapeChanged();
    markNeedsPaint();
  }

  @override
  WornAppearance appearanceOn(GlassAppearance defaultAppearance) {
    final size = hasSize ? paintSize : Size.zero;
    if (_worn case final worn?
        when size == _wornAt && identical(defaultAppearance, _wornOver)) {
      return worn;
    }
    _wornAt = size;
    _wornOver = defaultAppearance;
    return _worn = shownAppearance(
      _appearance,
      layerDefault: defaultAppearance,
      tint: _tint,
      visibility: _visibility,
    ).wear(size);
  }

  LiquidShape _shape;

  @override
  LiquidShape get shape => _shape;
  set shape(LiquidShape value) {
    if (_shape == value) return;
    _shape = value;
    markNeedsPaint();
    _outlineChanged();
  }

  List<ShapeShadow>? _shadows;
  @override
  List<ShapeShadow>? get shadows => _shadows;
  set shadows(List<ShapeShadow>? value) {
    if (_shadows == value) return;
    _shadows = value;
    _shapeChanged();
    markNeedsPaint();
  }

  DrawnPlace _place;

  static GlassGroupLink? _groupOf(DrawnPlace place) => switch (place) {
    InGroup(:final group) => group,
    OnLayer() => null,
  };

  void _shapeChanged() {
    switch (_place) {
      case InGroup(:final group):
        group.notifyShapeChanged(this);
      case OnLayer():
        markGeometryToCompare();
    }
  }

  void _outlineChanged() {
    switch (_place) {
      case InGroup(:final group):
        group.notifyShapeChanged(this);
      case OnLayer():
        markGeometryToRebuild();
    }
  }

  /// Registers this shape where it draws ([place]): grouped glass with its
  /// blend group, which packs it, standalone glass with its layer, as a
  /// geometry node of its own.
  void bindPlace(DrawnPlace place) {
    final from = _groupOf(_place);
    final moves = place != _place;
    if (moves) _reportGlow(draws: false);
    switch (place) {
      case InGroup(:final group):
        renderLink = null;
        _place = place;
        if (!identical(group, from)) {
          from?.unregisterShape(this);
          group.registerShape(this);
        }
      case OnLayer(:final link):
        _place = place;
        from?.unregisterShape(this);
        renderLink = link;
    }
    if (moves && glow != null) _reportGlow(draws: true);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _groupOf(_place)?.registerShape(this);
    if (glow != null) _reportGlow(draws: true);
  }

  @override
  void detach() {
    _reportGlow(draws: false);
    _groupOf(_place)?.unregisterShape(this);
    super.detach();
  }

  @override
  void liveGlowChanged() {
    if (attached) _reportGlow(draws: glow != null);
  }

  void _reportGlow({required bool draws}) =>
      _place.link.reportGlow(this, draws: draws);

  @override
  void performLayout() {
    super.performLayout();
    _shapeChanged();
  }

  @override
  void livePaintSizeChanged() {
    // A size change must not pass for the pure move a retained frame can
    // follow by translation.
    _outlineChanged();
    markNeedsPaint();
  }

  @override
  Iterable<LiquidGlassShapeRenderObject> get gatheredShapes =>
      hasSize ? [this] : const [];

  @override
  (Rect, List<ShapeGeometry>, bool) gatherShapeData(LayerDefaults defaults) {
    if (!hasSize) return (Rect.zero, const [], false);
    final shapeData = ShapeGeometry(
      renderObject: this,
      shape: shape,
      appearance: appearanceOn(defaults.appearance),
      shapeBounds: Offset.zero & paintSize,
      shadows: castShadowsOn(defaults.shadows),
    );
    final cached = geometry?.shapes ?? const <ShapeGeometry>[];
    final outlineChanged =
        cached.length != 1 || !cached.first.sameOutline(shapeData);
    return (shapeData.shapeBounds, [shapeData], outlineChanged);
  }
}

/// Moves and scales a live glass and its child to the frame's rect
/// at paint.
///
/// [applyPaintTransform] reports the move, so the layer, which polls
/// [getTransformTo] when it paints, draws the shape where the child is
/// drawn. Hit testing follows the layout box.
class RenderLiveGlassFrame extends RenderProxyBox {
  /// Creates a frame that follows [frame].
  RenderLiveGlassFrame({required this._frame});

  /// The frame this glass is moved and scaled to.
  ValueListenable<RawShapeFrame> get frame => _frame;
  ValueListenable<RawShapeFrame> _frame;
  set frame(ValueListenable<RawShapeFrame> value) {
    if (identical(_frame, value)) return;
    if (attached) {
      _frame.removeListener(_onFrame);
      value.addListener(_onFrame);
    }
    _frame = value;
    _onFrame();
  }

  RawShapeFrame? _placed;

  void _onFrame() {
    final frame = _frame.value;
    final placed = _placed;
    if (placed != null &&
        frame.rect == placed.rect &&
        frame.scaleX == placed.scaleX &&
        frame.scaleY == placed.scaleY) {
      return;
    }
    _placed = frame;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  /// The move and scale of the child, or null when it draws where it was
  /// laid out.
  Matrix4? get _transform => _placed?.bodyIn(size).toBox;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frame.addListener(_onFrame);
    _onFrame();
  }

  @override
  void detach() {
    _frame.removeListener(_onFrame);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final transform = _transform;
    if (child == null || transform == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      transform,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    if (_transform case final move?) transform.multiply(move);
  }
}
