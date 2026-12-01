import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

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

/// Teaches the frame's composer about layer types of other packages, once it
/// is installed (`installLiquidGlassComposer`).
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
}

/// What [layer] adds around its children, as its type registered with
/// [LiquidGlassUnderlay.registerLayer], or null for a type nobody registered.
LiquidGlassUnderlayEffects? underlayEffectsOf(Layer layer) =>
    LiquidGlassUnderlay._effects[layer.runtimeType]?.call(layer);
