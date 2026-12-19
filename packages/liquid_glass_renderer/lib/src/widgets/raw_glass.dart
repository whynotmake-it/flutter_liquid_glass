import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_place.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/live_paint_size.dart';
import 'package:liquid_glass_renderer/src/widgets/glass_host.dart';
import 'package:liquid_glass_renderer/src/widgets/glass_pixel_ratio.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_blend_group.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_visibility.dart';
import 'package:liquid_glass_renderer/src/widgets/optimized_clip.dart';
import 'package:liquid_glass_renderer/src/widgets/platform_blur.dart';

/// A liquid glass shape.
///
/// It draws where the tree puts it:
///
///  * on the nearest `LiquidGlassLayer` above it, which there must be, beside
///    the layer's other shapes, sharing the layer's settings and its read of
///    the backdrop;
///  * in the nearest [LiquidGlassBlendGroup], when one lies between it and
///    that layer: it blends with the group's other shapes;
///  * inside the [child] of another `LiquidGlass`, on a layer of its own with
///    the settings of the layer around it, so glass on glass never draws into
///    the same sample.
///
/// A shape that needs settings of its own goes in a `LiquidGlassLayer` of
/// its own.
///
/// ## Transforms
///
/// The glass follows the shape's layout position and transforms applied by
/// widgets like [Transform] or [RotatedBox]. Transforms applied only to the
/// paint canvas, for example by a [Flow] delegate or a
/// `PaintingContext.pushTransform` call that does not push a composited
/// layer, are invisible to the glass: the [child] will transform but the
/// glass stays behind. In those cases, apply the transform with a widget
/// like [Transform] instead.
class RawGlass extends StatefulWidget {
  /// Creates a glass [shape] behind [child].
  const RawGlass({
    required this.child,
    required LiquidShape this.shape,
    this.clipBehavior = Clip.hardEdge,
    this.shadows,
    this.appearance,
    this.tint,
    super.key,
  }) : frame = null;

  /// Creates a shape whose geometry, tint and visibility follow [frame],
  /// wearing [appearance] and casting [shadows].
  ///
  /// Every notification of [frame] writes the new frame straight into the
  /// shape's render objects, on real and fake glass alike, and builds
  /// nothing; the frame's rect and scale never lay out anything either.
  ///
  /// The child is laid out in the widget's box and drawn centered on the
  /// frame's rect, so content stays in the middle of glass that grows or
  /// shrinks.
  ///
  /// Hit testing follows the box the widget was laid out in, not the rect
  /// the frame draws it at, as iOS hit-tests a view where it is laid out
  /// rather than where an animation shows it.
  const RawGlass.live({
    required ValueListenable<LiquidGlassShapeFrame> this.frame,
    required this.child,
    this.clipBehavior = Clip.hardEdge,
    this.shadows,
    this.appearance,
    super.key,
  }) : shape = null,
       tint = null;

  /// The child of this widget.
  ///
  /// Painted above the glass effect and clipped by [clipBehavior].
  final Widget child;

  /// {@template liquid_glass_renderer.LiquidGlass.shape}
  /// The shape of this glass.
  /// {@endtemplate}
  ///
  /// Null for a live shape ([RawGlass.live]), which takes it from its
  /// [frame].
  final LiquidShape? shape;

  /// The source of a live shape's frames, or null for a fixed shape.
  final ValueListenable<LiquidGlassShapeFrame>? frame;

  /// The clip behavior of this glass.
  ///
  /// Defaults to [Clip.hardEdge], so [child] is clipped to the glass shape.
  final Clip clipBehavior;

  /// The list of shadows to paint.
  ///
  /// A containing `LiquidGlassLayer` composes shadows from its real shapes
  /// together and cuts every glass silhouette out of the combined stack; a
  /// shape alone on its layer casts them as
  /// [LiquidGlassSilhouette.paintShadows] does.
  ///
  /// Null to cast the layer's (`RawGlassLayer.shadows`).
  final List<ShapeShadow>? shadows;

  /// Color and materialization override for this shape.
  ///
  /// Omit this to inherit the containing layer's default appearance.
  final GlassAppearance? appearance;

  /// The tint the shape wears over its [appearance] or its layer's, which
  /// follows that appearance as it changes; null for that appearance's own,
  /// and for a live shape, which takes it from its [frame].
  final Color? tint;

  @override
  State<RawGlass> createState() => _LiquidGlassState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('shape', shape, defaultValue: null))
      ..add(DiagnosticsProperty('frame', frame, defaultValue: null))
      ..add(
        EnumProperty('clipBehavior', clipBehavior, defaultValue: Clip.hardEdge),
      )
      ..add(IterableProperty('shadows', shadows, defaultValue: null))
      ..add(DiagnosticsProperty('appearance', appearance, defaultValue: null))
      ..add(ColorProperty('tint', tint, defaultValue: null));
  }
}

class _LiquidGlassState extends State<RawGlass> {
  /// Keeps [RawGlass.child] mounted when the shape turns live or fixed,
  /// or moves onto or off a layer of its own.
  final _childKey = GlobalKey(debugLabel: 'LiquidGlass.child');

  // The render objects a live frame is written into, and the frame they
  // last took.
  final _rawKey = GlobalKey(debugLabel: 'LiquidGlass.raw');
  final _fadeKey = GlobalKey(debugLabel: 'LiquidGlass.fade');
  LiquidGlassShapeFrame? _last;
  late GlassAppearance _defaultAppearance;
  double _visibility = 1;

  @override
  void initState() {
    super.initState();
    widget.frame?.addListener(_onFrame);
  }

  @override
  void didUpdateWidget(covariant RawGlass oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.frame, widget.frame)) {
      oldWidget.frame?.removeListener(_onFrame);
      widget.frame?.addListener(_onFrame);
    }
  }

  // Taken out of the tree, the glass hears no frame: its render objects are
  // leaving, or are built again with the frame's value where it goes back in.
  @override
  void deactivate() {
    widget.frame?.removeListener(_onFrame);
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _last = null;
    widget.frame?.addListener(_onFrame);
  }

  @override
  void dispose() {
    widget.frame?.removeListener(_onFrame);
    super.dispose();
  }

  void _onFrame() {
    final frame = widget.frame!.value;
    final last = _last;
    _last = frame;
    // The rect and scale reach the render objects that listen to the frame.
    if (last != null &&
        frame.shape == last.shape &&
        frame.tint == last.tint &&
        frame.visibility == last.visibility) {
      return;
    }
    final appearance = _visibleAppearance(widget.appearance);
    if (_rawKey.currentContext?.findRenderObject()
        case final RenderLiquidGlass raw) {
      raw
        ..shape = frame.shape
        ..tint = frame.tint
        ..visibility = _shownVisibility;
    }
    if (_fadeKey.currentContext?.findRenderObject()
        case final RenderOpacity fade) {
      fade.opacity = drawnVisibility(appearance.visibility);
    }
  }

  LiquidShape get _shape => widget.frame?.value.shape ?? widget.shape!;

  Color? get _tint => switch (widget.frame) {
    final frame? => frame.value.tint,
    null => widget.tint,
  };

  double get _shownVisibility =>
      _visibility * (widget.frame?.value.visibility ?? 1);

  Widget get _keyedChild {
    final child = KeyedSubtree(
      key: _childKey,
      child: GlassHost(place: const InBody(), child: widget.child),
    );
    return switch (widget.frame) {
      final frame? => _CenteredOnRect(live: frame, child: child),
      null => child,
    };
  }

  @override
  Widget build(BuildContext context) {
    _last = widget.frame?.value;
    final glass = _buildShape(context);
    final frame = widget.frame;
    return frame == null ? glass : _LiveGlassFrame(frame: frame, child: glass);
  }

  Widget _buildShape(BuildContext context) {
    return GlassHost.of(context)?.place is InBody
        ? nestedGlassLayer(context, _buildGlass)
        : _buildGlass(context);
  }

  GlassAppearance _visibleAppearance(GlassAppearance? own) => shownAppearance(
    own,
    layerDefault: _defaultAppearance,
    tint: _tint,
    visibility: _shownVisibility,
  );

  Widget _buildGlass(BuildContext context) {
    _defaultAppearance = LiquidGlassRenderScope.defaultAppearanceOf(context);
    _visibility = LiquidGlassVisibility.of(context);
    final shape = _shape;
    final own = switch (widget.appearance) {
      final appearance? => withPlatformBlur(appearance),
      null => null,
    };
    final appearance = _visibleAppearance(own);
    final place = switch (GlassHost.of(context)?.place) {
      final DrawnPlace place => place,
      _ => throw noLiquidGlassLayerError(context),
    };
    return _RawLiquidGlass(
      key: _rawKey,
      place: place,
      appearance: own,
      tint: _tint,
      visibility: _shownVisibility,
      devicePixelRatio: glassDevicePixelRatioOf(context),
      shape: shape,
      shadows: widget.shadows,
      live: widget.frame,
      child: OptimizedClip(
        shape: shape,
        clipBehavior: widget.clipBehavior,
        live: widget.frame,
        child: Opacity(
          key: _fadeKey,
          opacity: drawnVisibility(appearance.visibility),
          child: _keyedChild,
        ),
      ),
    );
  }
}

class _RawLiquidGlass extends SingleChildRenderObjectWidget {
  const _RawLiquidGlass({
    required super.child,
    required this.shape,
    required this.shadows,
    required this.place,
    required this.appearance,
    required this.tint,
    required this.visibility,
    required this.devicePixelRatio,
    required this.live,
    super.key,
  });

  final LiquidShape shape;

  final ValueListenable<LiquidGlassShapeFrame>? live;

  final List<ShapeShadow>? shadows;

  final DrawnPlace place;

  final GlassAppearance? appearance;

  final Color? tint;

  final double visibility;

  final double devicePixelRatio;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderLiquidGlass(
      shape: shape,
      shadows: shadows,
      place: place,
      appearance: appearance,
      tint: tint,
      visibility: visibility,
      devicePixelRatio: devicePixelRatio,
    )..live = live;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLiquidGlass renderObject,
  ) {
    renderObject
      ..shape = shape
      ..shadows = shadows
      ..appearance = appearance
      ..tint = tint
      ..visibility = visibility
      ..devicePixelRatio = devicePixelRatio
      ..live = live
      ..bindPlace(place);
  }
}

class _LiveGlassFrame extends SingleChildRenderObjectWidget {
  const _LiveGlassFrame({required this.frame, required super.child});

  final ValueListenable<LiquidGlassShapeFrame> frame;

  @override
  RenderLiveGlassFrame createRenderObject(BuildContext context) =>
      RenderLiveGlassFrame(frame: frame);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLiveGlassFrame renderObject,
  ) {
    renderObject.frame = frame;
  }
}

class _CenteredOnRect extends SingleChildRenderObjectWidget {
  const _CenteredOnRect({required this.live, required super.child});

  final ValueListenable<LiquidGlassShapeFrame> live;

  @override
  _RenderCenteredOnRect createRenderObject(BuildContext context) =>
      _RenderCenteredOnRect()..live = live;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCenteredOnRect renderObject,
  ) {
    renderObject.live = live;
  }
}

class _RenderCenteredOnRect extends RenderProxyBox with LivePaintSize {
  Offset get _shift => hasSize ? body.childOffset : Offset.zero;

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset + _shift);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }
}
