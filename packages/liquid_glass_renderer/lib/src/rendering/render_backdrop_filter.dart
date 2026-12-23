import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';

/// Paints its child over a [LiquidGlassBackdropFilterLayer] of [effect],
/// clipped to its own bounds: what `LiquidGlassBackdropFilter` (from
/// `widgets.dart`) draws.
class RenderLiquidGlassBackdropFilter extends RenderProxyBox
    with LiquidGlassBackdropFilterHost {
  /// Creates the render object of a filter of [effect] composited by
  /// [blendMode] under [child], drawn while [enabled], whose read shares the
  /// backdrop of [backdropKey] where given.
  RenderLiquidGlassBackdropFilter({
    required this._effect,
    this._blendMode = BlendMode.srcOver,
    this._enabled = true,
    this._backdropKey,
    RenderBox? child,
  }) : super(child);

  /// What the filter does to what lies under it.
  LiquidGlassFilterEffect get effect => _effect;
  LiquidGlassFilterEffect _effect;
  set effect(LiquidGlassFilterEffect value) {
    if (value == _effect) return;
    _effect = value;
    markNeedsPaint();
  }

  /// How the filtered backdrop composites over the backdrop.
  BlendMode get blendMode => _blendMode;
  BlendMode _blendMode;
  set blendMode(BlendMode value) {
    if (value == _blendMode) return;
    _blendMode = value;
    markNeedsPaint();
  }

  /// Whether the filter is drawn: false paints the child alone, as
  /// [RenderBackdropFilter.enabled] does.
  bool get enabled => _enabled;
  bool _enabled;
  set enabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  /// The backdrop the filter's read shares with every other read of the
  /// key ([LiquidGlassBackdropFilterLayer.backdropKey]), or null for one of
  /// its own.
  BackdropKey? get backdropKey => _backdropKey;
  BackdropKey? _backdropKey;
  set backdropKey(BackdropKey? value) {
    if (value == _backdropKey) return;
    _backdropKey = value;
    markNeedsPaint();
  }

  final _layer = LayerHandle<LiquidGlassBackdropFilterLayer>();

  @override
  LiquidGlassBackdropFilterLayer? get backdropFilterLayer => _layer.layer;

  @override
  bool get alwaysNeedsCompositing => _enabled;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_enabled) {
      _layer.layer = null;
      super.paint(context, offset);
      return;
    }
    final clip = offset & size;
    final layer =
        (_layer.layer ??= LiquidGlassBackdropFilterLayer(
            effect: _effect,
            clip: clip,
            blendMode: _blendMode,
          ))
          ..effect = _effect
          ..clip = clip
          ..blendMode = _blendMode
          ..backdropKey = _backdropKey;
    if (kDebugMode) layer.debugCreator = debugCreator ?? this;
    context.pushLayer(layer, super.paint, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}
