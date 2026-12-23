import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/surfaces/highlight.dart';
import 'package:apple_liquid_glass/src/surfaces/scroll_edge.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/rendering.dart';
import 'package:meta/meta.dart';

bool _taught = false;

/// Installs the renderer's composer for this package's glass, so it draws
/// from copies of what lies under it, and teaches the copies how the motion
/// layers draw: pages and controls move on them, and what lies under a
/// copy's glass or scroll edge is drawn again only from layers the renderer
/// knows. It also says which render objects around a control's glass paint
/// nothing under it, so the glass of a list's rows shares one read. Content
/// under a scroll view's bands is faded in the renderer's
/// seeded mask, so a fill in it that reads its backdrop keeps its fill.
@internal
void useLiquidComposer() {
  installLiquidGlassComposer();
  if (_taught) return;
  _taught = true;
  layerOfScrollEdgeFades = _seededMask;
  LiquidGlassUnderlay.registerLayer<MotionTransitionLayer>(
    (layer) => LiquidGlassUnderlayEffects(
      transform: layer.total,
      clip: layer.clip,
      alpha: layer.alpha,
      blurSigma: layer.blur,
    ),
  );
  LiquidGlassUnderlay.registerRenderObjects({
    InputRegion.renderObjectType,
    RenderGlassHighlight,
  });
}

ContainerLayer _seededMask(
  ContainerLayer? old,
  List<({Rect rect, Shader shader})> fades,
  Rect bounds,
) => (old is LiquidGlassSeededMaskLayer ? old : LiquidGlassSeededMaskLayer())
  ..fades = fades
  ..seedClip = bounds;
