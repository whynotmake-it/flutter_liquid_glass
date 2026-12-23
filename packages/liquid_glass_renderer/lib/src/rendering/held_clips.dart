import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/rendering/ancestor_clip.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/clip_shape.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/opacity_pass_seed.dart';
import 'package:liquid_glass_renderer/src/rendering/seeded_mask_layer.dart';
import 'package:meta/meta.dart';

/// A clip of a layer above a backdrop read, added again around the read:
/// its shape in the clip's coordinates, and the transforms between those
/// and the reading layer's.
///
/// Impeller reads a backdrop in a pass it restarts, into which it adds again
/// the clips it still holds; once a clip that cut nothing (a scroll view's
/// rect the size of a rounded sheet) is restored inside a rounded clip, the
/// rounded one is no longer among them, and the read fills its corners
/// (Flutter 3.50). Added again around the read, it is among them.
@internal
typedef HeldClip = ({
  ClipShape shape,
  Clip behavior,
  Matrix4 toClip,
  Matrix4 toLayer,
});

/// The clips other than rects that [from] and the layers above it add
/// around [layer], outermost first, up to a layer that draws its children in
/// a pass of their own, a clip that saves a layer among them: a backdrop read
/// under it restarts only that pass, and the clips above cut the pass as it
/// is drawn into the one around it. A rect is left out: a read is clipped to
/// a rect of its own, which a rect above cuts in Impeller's coverage all the
/// same.
@internal
List<HeldClip> heldClipsAround(Layer layer, ContainerLayer? from) {
  List<HeldClip>? held;
  for (var above = from; above != null; above = above.parent) {
    if (opensPass(above)) break;
    final (clip, behavior) = clipOfLayer(above);
    if (behavior == Clip.none) continue;
    final shape = shapeOfLayerClip(clip);
    if (shape == null || shape is RectClip) continue;
    final toClip = layerToAncestorNow(layer, above);
    final toLayer = Matrix4.tryInvert(toClip);
    if (toLayer == null) continue;
    (held ??= []).add((
      shape: shape,
      behavior: behavior,
      toClip: toClip,
      toLayer: toLayer,
    ));
  }
  return held?.reversed.toList() ?? const [];
}

/// Pushes [held] onto [builder], outermost first: how many layers to pop
/// after the read, and the outermost layer pushed, which a retained add of
/// the reading layer adds again with the read inside.
@internal
({int pushed, ui.EngineLayer? outermost}) pushHeldClips(
  ui.SceneBuilder builder,
  List<HeldClip> held,
) {
  var pushed = 0;
  ui.EngineLayer? outermost;
  for (final clip in held) {
    final moved = !clip.toClip.isIdentity();
    final into = moved ? builder.pushTransform(clip.toLayer.storage) : null;
    final shaped = clip.shape.push(builder, clip.behavior);
    if (moved) builder.pushTransform(clip.toClip.storage);
    outermost ??= into ?? shaped;
    pushed += moved ? 3 : 1;
  }
  return (pushed: pushed, outermost: outermost);
}

/// Whether [layer] draws its children in a pass of their own.
@internal
bool opensPass(ContainerLayer layer) => switch (layer) {
  OpacityLayer(:final alpha) => alpha != 255,
  final OpacitySeedLayer seed => seed.seeded,
  LiquidGlassSeededMaskLayer(:final fades) => fades.isNotEmpty,
  ImageFilterLayer _ ||
  ColorFilterLayer _ ||
  ShaderMaskLayer _ ||
  BackdropFilterLayer _ => true,
  LiquidGlassBackdropFilterLayer(:final drawsInOwnPass) => drawsInOwnPass,
  _ => clipOfLayer(layer).$2 == Clip.antiAliasWithSaveLayer,
};
