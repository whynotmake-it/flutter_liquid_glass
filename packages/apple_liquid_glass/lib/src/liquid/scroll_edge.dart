import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/liquid/underlay_layers.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:meta/meta.dart';

/// A scroll edge effect as [details] describe it, whose band blurs the
/// content under it before the content dissolves toward the background.
@internal
class const ScrollEdge({
  /// What to draw.
  required final GlassScrollEdgeDetails details,
  super.key,
}) extends StatelessWidget {
  /// Creates the effect.
  this;

  @override
  Widget build(BuildContext context) {
    final traits = GlassTraits.of(context);
    return ScrollEdgeBand(
      details: details,
      paint: _EdgePaint(
        details: details,
        brightness: traits.brightness,
        devicePixelRatio: traits.viewPixelRatio,
      ),
    );
  }
}

class const _EdgePaint({
  required final GlassScrollEdgeDetails details,
  required final Brightness brightness,
  required final double devicePixelRatio,
}) extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) {
    useLiquidComposer();
    return _RenderEdge(
      details: details,
      brightness: brightness,
      devicePixelRatio: devicePixelRatio,
    )..following = followsMotion(context);
  }

  @override
  void updateRenderObject(BuildContext context, _RenderEdge renderObject) {
    renderObject.details = details;
    renderObject.brightness = brightness;
    renderObject.devicePixelRatio = devicePixelRatio;
    renderObject.following = followsMotion(context);
  }
}

/// The blur of the band under the flat effect's fade and hairline: the
/// presence fades the blurred backdrop through its alpha, as an opacity
/// layer above a blur would read an empty backdrop. The blur reads a copy
/// of the backdrop only as far around the band as its kernel reaches.
class _RenderEdge({
  required super.details,
  required super.brightness,
  required super.devicePixelRatio,
}) extends RenderScrollEdge with LiquidGlassBackdropFilterHost {
  final _blur = LayerHandle<LiquidGlassBackdropFilterLayer>();

  @override
  LiquidGlassBackdropFilterLayer? get backdropFilterLayer => _blur.layer;

  @override
  bool updateBand(double presence) {
    final blur = _blur.layer;
    if (blur == null) return false;
    blur.effect = bandAt(presence);
    return true;
  }

  @override
  void dropBand() => _blur.layer = null;

  @override
  void paintBand(
    PaintingContext context,
    Offset offset,
    double presence,
    PaintingContextCallback fade,
  ) {
    final box = offset & bandSize;
    final band = bandAt(presence);
    final blur =
        (_blur.layer ??= LiquidGlassBackdropFilterLayer(
            effect: band,
            clip: box,
          ))
          ..effect = band
          ..clip = box;
    context.pushLayer(blur, fade, offset);
  }
}
