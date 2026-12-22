import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/rendering.dart'
    show LiquidGlassGroundLayer;
import 'package:meta/meta.dart' show internal;

/// Fills its box with [color] under [child], as a [ColoredBox] does, and an
/// opaque one says so to the glass in [child]: the glass reads what lies on
/// the fill and nothing under it, so where the fill moves with all it holds,
/// as a page that slides in, the glass is not drawn again.
///
/// It fills what moves or stands as one: a page, a cover, a docked sheet. The
/// fill is a layer of its own, which a list's cell is too small to pay for.
@internal
class const GlassGround({
  /// The color of the fill.
  required final Color color,
  super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Creates the fill.
  this;

  @override
  RenderGlassGround createRenderObject(BuildContext context) =>
      RenderGlassGround(color: color);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderGlassGround renderObject,
  ) => renderObject.color = color;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(ColorProperty('color', color));
  }
}

/// The render object of a [GlassGround].
@internal
class RenderGlassGround({required var Color _color})
    extends RenderProxyBoxWithHitTestBehavior {
  /// Creates the fill of [color].
  this : super(behavior: HitTestBehavior.opaque);

  final _ground = LayerHandle<LiquidGlassGroundLayer>();

  /// The color of the fill.
  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    final wasOpaque = alwaysNeedsCompositing;
    _color = value;
    if (alwaysNeedsCompositing != wasOpaque) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _color.a == 1;

  @override
  void dispose() {
    _ground.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final rect = offset & size;
    if (rect.isEmpty) {
      _ground.layer = null;
    } else if (_color.a < 1) {
      _ground.layer = null;
      context.canvas.drawRect(rect, Paint()..color = _color);
    } else {
      final last = _ground.layer;
      context.addLayer(
        last != null && last.rect == rect && last.color == _color
            ? last
            : _ground.layer = LiquidGlassGroundLayer(rect, color: _color),
      );
    }
    super.paint(context, offset);
  }
}
