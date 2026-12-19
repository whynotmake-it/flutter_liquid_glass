import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/rendering/clip_shape.dart';
import 'package:liquid_glass_renderer/src/rendering/follower_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/retained_glass_clip.dart';

Rect? _approximateClip(RenderObject ancestor, RenderObject child) =>
    ancestor.describeApproximatePaintClip(child);

/// The clip [ancestor] paints around [child], in [ancestor]'s coordinates,
/// or `null` when it does not clip: the clip layers the framework pushes,
/// which Impeller derives a pass's coverage from.
///
/// A viewport counts only while its content overflows, mirroring
/// [RenderViewportBase.paint]; its approximate clip API reports per-sliver
/// semantics instead.
Rect? paintClipOfAncestor(RenderObject ancestor, RenderObject child) =>
    switch (clipShapeOf(ancestor)) {
      (_, Clip.none) => null,
      (final shape, _) => shape.bounds,
      null => switch (ancestor) {
        RenderView(:final size) => Offset.zero & size,
        _ => _approximateClip(ancestor, child),
      },
    };

/// How [node] clips what it paints, worked out when called, or null for a
/// render object that does not clip: the one list of the clip render
/// objects glass knows.
(ClipShape, Clip) Function()? clipOf(RenderObject node) => switch (node) {
  final RenderClipRect clip => () => (
    RectClip(clip.clipper?.getClip(clip.size) ?? Offset.zero & clip.size),
    clip.clipBehavior,
  ),
  final RenderClipRRect clip => () => (
    RRectClip(
      clip.clipper?.getClip(clip.size) ??
          clip.borderRadius
              .resolve(clip.textDirection)
              .toRRect(Offset.zero & clip.size),
    ),
    clip.clipBehavior,
  ),
  final RenderClipRSuperellipse clip => () => (
    RSuperellipseClip(
      clip.clipper?.getClip(clip.size) ??
          clip.borderRadius
              .resolve(clip.textDirection)
              .toRSuperellipse(Offset.zero & clip.size),
    ),
    clip.clipBehavior,
  ),
  final RenderClipOval clip => () => (
    OvalClip(clip.clipper?.getClip(clip.size) ?? Offset.zero & clip.size),
    clip.clipBehavior,
  ),
  final RenderClipPath clip => () => (
    switch (clip.clipper?.getClip(clip.size)) {
      final path? => PathClip(path),
      null => RectClip(Offset.zero & clip.size),
    },
    clip.clipBehavior,
  ),
  final RenderViewportBase viewport => () => (
    RectClip(Offset.zero & viewport.size),
    // As RenderViewportBase.paint does.
    _overflows(viewport) ? viewport.clipBehavior : Clip.none,
  ),
  _ => null,
};

/// The shape a clip render object paints, in its own coordinates, with the
/// behavior it paints it with, or null for a render object that is not a
/// clip.
(ClipShape, Clip)? clipShapeOf(RenderObject node) => clipOf(node)?.call();

/// The clip [layer] adds around its children as the layer holds it (a
/// [Rect], [RRect], [RSuperellipse], [Path] or [ClipShape]), with the
/// behavior it adds it with, or `(null, Clip.none)` for a layer that does
/// not clip: the one list of the clip layers glass knows.
(Object?, Clip) clipOfLayer(Layer layer) => switch (layer) {
  ClipRectLayer(:final clipRect, :final clipBehavior) => (
    clipRect,
    clipBehavior,
  ),
  ClipRRectLayer(:final clipRRect, :final clipBehavior) => (
    clipRRect,
    clipBehavior,
  ),
  ClipRSuperellipseLayer(:final clipRSuperellipse, :final clipBehavior) => (
    clipRSuperellipse,
    clipBehavior,
  ),
  ClipPathLayer(:final clipPath, :final clipBehavior) => (
    clipPath,
    clipBehavior,
  ),
  NativeClipLayer(:final enabled, :final shape, :final clipBehavior) => (
    enabled ? shape : null,
    clipBehavior,
  ),
  _ => (null, Clip.none),
};

/// The shape of a clip as [clipOfLayer] gives it, or null for none.
ClipShape? shapeOfLayerClip(Object? clip) => switch (clip) {
  final Rect rect => RectClip(rect),
  final RRect rrect => RRectClip(rrect),
  final RSuperellipse rse => RSuperellipseClip(rse),
  final Path path => PathClip(path),
  final ClipShape shape => shape,
  _ => null,
};

/// Whether [viewport]'s content paints past its bounds, by the rule the
/// viewport's own `hasVisualOverflow` follows: a sliver laid out with visual
/// overflow, or a shrink-wrapping viewport scrolled before its start.
bool _overflows(RenderViewportBase viewport) {
  if (viewport is RenderShrinkWrappingViewport && viewport.offset.pixels < 0) {
    return true;
  }
  for (var child = viewport.firstChild; child != null;) {
    if (child.geometry?.hasVisualOverflow ?? false) return true;
    child = viewport.childAfter(child);
  }
  return false;
}

/// Intersection of the paint clips above [node], in [node]'s coordinates, or
/// `null` when nothing above it clips.
///
/// Walks once to the root. The root view is skipped: its bounds are the
/// screen, which is the texture edge. Clips under a rotation or skew are
/// skipped too, as their bounding box would overstate what they keep.
Rect? localPaintClipAbove(RenderObject node) {
  Rect? result;
  // Chrome asks every frame through a tree with few clips: only a clip pays
  // for the transforms below it.
  var toAncestor = Matrix4.identity();
  var mapped = node;
  var child = node;
  final memo = FrameAncestors.current;
  // The boundaries passed since the last clip.
  List<RenderObject>? clear;
  for (
    var ancestor = child.parent;
    ancestor != null && ancestor.parent != null;
    child = ancestor, ancestor = ancestor.parent
  ) {
    final clip = paintClipOfAncestor(ancestor, child);
    if (clip != null) {
      clear?.clear();
      for (var at = mapped; !identical(at, ancestor); at = at.parent!) {
        final step = Matrix4.identity();
        applyPaintTransformNow(at.parent!, at, step);
        step.multiply(toAncestor);
        toAncestor = step;
      }
      mapped = ancestor;
      if (isRectilinearTransform(toAncestor)) {
        final toNode = Matrix4.tryInvert(toAncestor);
        if (toNode != null) {
          final local = MatrixUtils.transformRect(toNode, clip);
          result = result?.intersect(local) ?? local;
        }
      }
    }
    if (memo != null && ancestor.isRepaintBoundary) {
      if (memo.clearAbove(ancestor)) break;
      (clear ??= []).add(ancestor);
    }
  }
  if (memo != null && clear != null) clear.forEach(memo.noteClearAbove);
  return result;
}

/// Whether [transform] only scales and translates, so it maps rects to rects.
bool isRectilinearTransform(Matrix4 transform) {
  final m = transform.storage;
  const epsilon = ScreenPlace.tolerance;
  return m[1].abs() < epsilon &&
      m[4].abs() < epsilon &&
      m[3].abs() < epsilon &&
      m[7].abs() < epsilon;
}

/// Intersection of every ancestor clip of [node] in screen coordinates, or
/// `null` when nothing above [node] clips.
///
/// Each clip is mapped to the screen as [RenderObject.getTransformTo] with a
/// null target maps its owner, in one walk from the root down.
Rect? screenClipAbove(RenderObject node) {
  final path = <RenderObject>[node];
  for (
    var ancestor = node.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    path.add(ancestor);
  }
  Rect? result;
  final toScreen = Matrix4.identity();
  for (var i = path.length - 1; i > 0; i--) {
    final ancestor = path[i];
    final child = path[i - 1];
    final clip = paintClipOfAncestor(ancestor, child);
    if (clip != null) {
      final screenClip = MatrixUtils.transformRect(toScreen, clip);
      result = result?.intersect(screenClip) ?? screenClip;
    }
    // As getTransformTo(null) does, leave out the root view's own transform
    // (the device pixel ratio).
    if (i < path.length - 1) {
      applyPaintTransformNow(ancestor, child, toScreen);
    }
  }
  return result;
}
