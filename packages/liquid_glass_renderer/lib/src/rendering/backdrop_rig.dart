import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';

part 'package:liquid_glass_renderer/src/rendering/fake_backdrop_rig.dart';

/// How a surface reads its backdrop: directly, as a backdrop filter in a clip,
/// or over a copy of what lies under it, as the frame's plan says.
@internal
class BackdropRig {
  /// Creates a rig whose backdrop reads share the backdrop of [key], if any.
  BackdropRig({this.key});

  /// The backdrop this rig reads directly, shared with every other rig of the
  /// key, when the frame's plan gives it no other.
  final BackdropKey? key;

  final _filter = LayerHandle<BackdropFilterLayer>();
  final _clipPath = LayerHandle<ClipPathLayer>();
  final _clipRect = LayerHandle<ClipRectLayer>();

  final _slot = LayerHandle<GlassSlotLayer>();

  /// The filter layer the rig reads the backdrop with.
  BackdropFilterLayer? get filterLayer => _filter.layer;

  /// Whether the rig has painted its clip.
  bool get hasClip => _clipRect.layer != null || _clipPath.layer != null;

  /// Whether the last paint left room for a picture over a copy (see
  /// [paintBackdropRead]).
  bool get hasSlot => _slot.layer != null;

  /// The slot the last paint left for a picture over a copy, if any.
  GlassSlotLayer? get slot => _slot.layer;

  /// The clip the filter is painted in, if the rig painted one.
  ContainerLayer? get clip => _clipRect.layer ?? _clipPath.layer;

  /// Paints the backdrop read with [backdrop]: in a slot a planner can fill
  /// with a read of a copy instead where [slotFor], the tracking layer of the
  /// glass it reads for, is given, and straight into [context] otherwise.
  void paintBackdropRead(
    PaintingContext context,
    Offset offset, {
    required TransformTrackingLayer? slotFor,
    required PaintingContextCallback backdrop,
  }) {
    if (slotFor != null) {
      final slot = (_slot.layer ??= GlassSlotLayer())..tracking = slotFor;
      context.pushLayer(slot, backdrop, offset);
      return;
    }
    _slot.layer = null;
    backdrop(context, offset);
  }

  /// Leaves no slot until the next [paintBackdropRead].
  void releaseSlot() {
    _slot.layer = null;
  }

  /// Hands [filter] to the filter layer, which keeps the backdrop it shares
  /// ([shareBackdrop]), its own [key] until told another.
  void bindFilter(ui.ImageFilter filter) {
    (_filter.layer ??= _newFilterLayer())
      ..filter = filter
      ..backdropKey ??= key;
  }

  /// Has the filter layer read the backdrop of [group], or its own [key]
  /// without one: the group a read shares one backdrop under.
  void shareBackdrop(BackdropKey? group) {
    _filter.layer?.backdropKey = group ?? key;
  }

  // A filter made after the clip was painted goes into the clip: a retained
  // refresh does not paint.
  BackdropFilterLayer _newFilterLayer() {
    final backdrop = BackdropFilterLayer();
    (_clipRect.layer ?? _clipPath.layer)?.append(backdrop);
    return backdrop;
  }

  /// Takes the filter layer out of the tree.
  void releaseFilter() {
    _filter.layer?.remove();
    _filter.layer = null;
  }

  /// Paints the clip [outline] (or the rect [bounds] without one) and the
  /// filter in it, [offset] from [context]'s layer. Without [drawsFilter] the
  /// clip is empty.
  void paintBackdrop(
    PaintingContext context,
    Offset offset, {
    required Rect bounds,
    Path? outline,
    bool drawsFilter = true,
  }) {
    void paintFilter(PaintingContext clipContext, Offset clipOffset) {
      final backdrop = _filter.layer;
      if (!drawsFilter || backdrop == null) return;
      clipContext.pushLayer(backdrop, (_, _) {}, clipOffset);
    }

    if (outline == null) {
      _clipPath.layer = null;
      _clipRect.layer = context.pushClipRect(
        true,
        offset,
        bounds,
        paintFilter,
        oldLayer: _clipRect.layer,
      );
    } else {
      _clipRect.layer = null;
      final layer = context.pushClipPath(
        true,
        offset,
        bounds,
        outline,
        paintFilter,
        oldLayer: _clipPath.layer,
      );
      _clipPath.layer = layer;
    }
  }

  /// Sets the clip rect the rig has in place of an outline.
  void clipTo(Rect bounds) {
    final clip = _clipRect.layer;
    if (clip != null && clip.clipRect != bounds) clip.clipRect = bounds;
  }

  /// Releases every layer.
  void clear() {
    _slot.layer = null;
    _filter.layer = null;
    _clipPath.layer = null;
    _clipRect.layer = null;
  }
}
