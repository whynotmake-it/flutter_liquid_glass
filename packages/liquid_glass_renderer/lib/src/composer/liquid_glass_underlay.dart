import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart'
    show
        RenderAbstractLayoutBuilderMixin,
        RenderTapRegion,
        RenderTapRegionSurface;
import 'package:liquid_glass_renderer/src/rendering/painted_ink.dart';
import 'package:meta/meta.dart';

/// What a layer adds to the scene around its children, outermost first: a
/// [transform], a rounded [clip], an opacity of [alpha] and a Gaussian blur
/// of [blurSigma].
@immutable
final class LiquidGlassUnderlayEffects {
  /// Describes a layer that moves its children by [transform] (its offset
  /// included), clips them to [clip] in the transformed coordinates, fades
  /// them to [alpha] and blurs them by [blurSigma] logical pixels; what is
  /// left out adds nothing.
  const LiquidGlassUnderlayEffects({
    required this.transform,
    this.clip,
    this.alpha,
    this.blurSigma = 0,
  }) : assert(alpha == null || (alpha >= 0 && alpha <= 255), '0 to 255.'),
       assert(blurSigma >= 0, 'A blur has no negative sigma.');

  /// How the layer moves its children, its offset included.
  final Matrix4 transform;

  /// The rounded clip of the children, in the transformed coordinates, or
  /// null for none.
  final RRect? clip;

  /// The opacity of the children, 0 to 255 as [OpacityLayer.alpha] takes
  /// it, or null for a layer that adds none.
  final int? alpha;

  /// The sigma of the Gaussian blur of the children, in logical pixels;
  /// zero for none.
  final double blurSigma;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassUnderlayEffects &&
      other.transform == transform &&
      other.clip == clip &&
      other.alpha == alpha &&
      other.blurSigma == blurSigma;

  @override
  int get hashCode => Object.hash(transform, clip, alpha, blurSigma);

  @override
  String toString() =>
      'LiquidGlassUnderlayEffects(transform: $transform, clip: $clip, '
      'alpha: $alpha, blurSigma: $blurSigma)';
}

/// Teaches the frame's composer about layer and render object types of other
/// packages, once it is installed (`installLiquidGlassComposer`).
///
/// The composer draws glass and every `LiquidGlassBackdropFilterLayer` from
/// copies of what lies under them instead of reading their backdrop, which
/// spares the frame Impeller's backdrop passes. A copy is drawn from the
/// layer tree, so a layer type the composer does not know, painted before
/// the glass near it, keeps that glass reading its backdrop. Registering how
/// such a type draws lets the composer copy past it.
///
/// Unregistered, a container type keeps reading only the glass over what it
/// holds and the glass inside it, once the renderer has seen that its
/// `applyTransform` tells where it draws before the scene is built: from
/// the second frame that shows it. A type that places its children while
/// the scene is built, as `FollowerLayer` does, and any other layer type,
/// keep the glass inside the clip above them reading, or all of it.
abstract final class LiquidGlassUnderlay {
  static final _effects = <Type, LiquidGlassUnderlayEffects Function(Layer)>{};

  /// Registers how layers of type [T] draw: what [effects] returns for a
  /// layer, around its children. [effects] runs while a frame composites,
  /// so it must be cheap. Registering [T] again replaces what it had.
  ///
  /// It holds for [T] exactly: a subtype can add to the scene what [effects]
  /// does not say, as only its own registration can vouch it does not. A
  /// subtype of a layer type of Flutter's the composer copies past itself
  /// (transform, opacity, the filters, the clips, the leader and follower
  /// layers, annotated regions) is copied as that type, and registering it
  /// changes nothing. A subtype of [OffsetLayer] or [ContainerLayer] itself
  /// is not: registering it is what lets glass copy past it.
  static void registerLayer<T extends ContainerLayer>(
    LiquidGlassUnderlayEffects Function(T layer) effects,
  ) {
    _effects[T] = (layer) => effects(layer as T);
  }

  /// Forgets how layers of type [T] draw: glass over one reads its backdrop
  /// again.
  static void unregisterLayer<T extends ContainerLayer>() {
    _effects.remove(T);
  }

  static final _seenThrough = <Type>{};

  /// Says that the render objects of [types] paint nothing of their own
  /// before their children, which they paint in the order they visit them:
  /// those that lay out, listen or annotate, or paint over their children.
  ///
  /// Glass shares one read of what lies under it with glass painted earlier
  /// where nothing painted between the two lies under it. A picture does not
  /// say where in its repaint boundary it draws, so the composer asks the
  /// render objects round the glass: one of a type it does not know may have
  /// painted under all it holds, which keeps glass in it apart, as each row
  /// of a list whose rows are laid out by one. Flutter's own boxes that lay
  /// out, listen or annotate are known, but for a table; its slivers are not.
  ///
  /// It holds for a type exactly: a subtype can paint.
  static void registerRenderObjects(Set<Type> types) =>
      _seenThrough.addAll(types);

  /// Forgets that the render objects of [types] paint nothing before their
  /// children.
  static void unregisterRenderObjects(Set<Type> types) =>
      _seenThrough.removeAll(types);
}

/// What [layer] adds around its children, as its type registered with
/// [LiquidGlassUnderlay.registerLayer], or null for a type nobody registered.
LiquidGlassUnderlayEffects? underlayEffectsOf(Layer layer) =>
    LiquidGlassUnderlay._effects[layer.runtimeType]?.call(layer);

/// What [object] paints of its own: nothing where it is one of Flutter's that
/// lay out, clip, fade, listen or annotate, and nothing before its children
/// where its type is registered with
/// [LiquidGlassUnderlay.registerRenderObjects].
@internal
OwnPaint ownPaintOf(RenderObject object) {
  final type = object.runtimeType;
  // The render objects of a LayoutBuilder have no type to name.
  if (_paintsNothing.contains(type) ||
      object is RenderAbstractLayoutBuilderMixin) {
    return OwnPaint.none;
  }
  return LiquidGlassUnderlay._seenThrough.contains(type)
      ? OwnPaint.over
      : OwnPaint.any;
}

const _paintsNothing = <Type>{
  RenderAbsorbPointer,
  RenderAnimatedOpacity,
  RenderAnimatedSize,
  RenderAspectRatio,
  RenderBaseline,
  RenderBlockSemantics,
  RenderClipOval,
  RenderClipPath,
  RenderClipRRect,
  RenderClipRSuperellipse,
  RenderClipRect,
  RenderConstrainedBox,
  RenderConstrainedOverflowBox,
  RenderConstraintsTransformBox,
  RenderCustomMultiChildLayoutBox,
  RenderCustomSingleChildLayoutBox,
  RenderExcludeSemantics,
  RenderFittedBox,
  RenderFlex,
  RenderFractionalTranslation,
  RenderFractionallySizedOverflowBox,
  RenderIgnoreBaseline,
  RenderIgnorePointer,
  RenderIndexedSemantics,
  RenderIndexedStack,
  RenderIntrinsicHeight,
  RenderIntrinsicWidth,
  RenderLimitedBox,
  RenderListBody,
  RenderMergeSemantics,
  RenderMetaData,
  RenderMouseRegion,
  RenderOffstage,
  RenderOpacity,
  RenderPadding,
  RenderPointerListener,
  RenderPositionedBox,
  RenderProxyBox,
  RenderRepaintBoundary,
  RenderRotatedBox,
  RenderSemanticsAnnotations,
  RenderSemanticsGestureHandler,
  RenderSizedOverflowBox,
  RenderStack,
  RenderTapRegion,
  RenderTapRegionSurface,
  RenderTransform,
  RenderWrap,
};
