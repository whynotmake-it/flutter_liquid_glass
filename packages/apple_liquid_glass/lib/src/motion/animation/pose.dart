import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/src/motion/animation/traits.dart';
import 'package:flutter/foundation.dart';

/// How a piece of content looks at one moment of a motion: moved, scaled
/// and turned about a pivot of its own box, faded and blurred.
///
/// The one look value of the motion libraries: a `SymbolEffectMotion`
/// composes its effects into one, a `ContentTransition` and a
/// `NumericTextTransition` answer one for leaving and arriving content, and a
/// `MotionTransition` draws one from its `pose`.
///
/// SwiftUI: what the `offset`, `scaleEffect`, `rotationEffect`, `opacity`
/// and `blur` modifiers of a transition's modifier add up to.
///
/// See also:
///
///  * `MotionTransition`, which shows a pose on its child.
///  * `ContentTransition`, which answers poses for content that comes and
///    goes.
///  * `SymbolEffectMotion`, which composes one from effects.
@immutable
final class const MotionPose({
  /// A move, in logical pixels.
  final Offset offset = Offset.zero,

  /// A move in fractions of the content's own size, added to [offset]:
  /// `Offset(0, -1)` moves content up by its height.
  final Offset offsetFraction = Offset.zero,

  /// A uniform scale about the pivot.
  final double scale = 1,

  /// A turn about the pivot, in radians.
  final double rotation = 0,

  /// The opacity, from 0 to 1.
  final double opacity = 1,

  /// The blur sigma, in logical pixels.
  final double blur = 0,
}) {
  /// Creates a pose; every field defaults to identity.
  this : assert(blur >= 0, 'blur is a sigma and cannot be negative');

  /// The pose [t] of the way from [a] to [b], a null end standing for
  /// [identity]; a field equal at both ends keeps its value.
  static MotionPose? lerp(MotionPose? a, MotionPose? b, double t) {
    if (identical(a, b)) return a;
    final from = a ?? identity;
    final to = b ?? identity;
    return MotionPose(
      offset: _lerpOffset(from.offset, to.offset, t),
      offsetFraction: _lerpOffset(from.offsetFraction, to.offsetFraction, t),
      scale: lerpDouble(from.scale, to.scale, t)!,
      rotation: lerpDouble(from.rotation, to.rotation, t)!,
      opacity: lerpDouble(from.opacity, to.opacity, t)!,
      blur: math.max(0, lerpDouble(from.blur, to.blur, t)!),
    );
  }

  /// The pose that changes nothing.
  static const MotionPose identity = MotionPose();

  static Offset _lerpOffset(Offset a, Offset b, double t) =>
      a == b ? a : Offset.lerp(a, b, t)!;

  /// Whether this pose changes nothing.
  bool get isIdentity => this == identity;

  /// The move of content of [size], [offset] and [offsetFraction] together.
  Offset offsetFor(Size size) =>
      offset +
      Offset(offsetFraction.dx * size.width, offsetFraction.dy * size.height);

  /// This pose and [other] worn by the same content at once, as two
  /// motions on one layer add up: moves and turns add, scales and opacities
  /// multiply, and blurs combine as two Gaussian blurs in a row do.
  MotionPose compose(MotionPose other) => MotionPose(
    offset: offset + other.offset,
    offsetFraction: offsetFraction + other.offsetFraction,
    scale: scale * other.scale,
    rotation: rotation + other.rotation,
    opacity: opacity * other.opacity,
    blur: math.sqrt(blur * blur + other.blur * other.blur),
  );

  @override
  bool operator ==(Object other) =>
      other is MotionPose &&
      other.offset == offset &&
      other.offsetFraction == offsetFraction &&
      other.scale == scale &&
      other.rotation == rotation &&
      other.opacity == opacity &&
      other.blur == blur;

  @override
  int get hashCode =>
      Object.hash(offset, offsetFraction, scale, rotation, opacity, blur);

  /// This look as content wears it under [traits]: under Reduce Motion its
  /// opacity alone, so the content comes and goes in place.
  MotionPose wornUnder(MotionTraits traits) =>
      traits.reduceMotion ? MotionPose(opacity: opacity) : this;

  @override
  String toString() =>
      'MotionPose(offset: $offset, offsetFraction: $offsetFraction, '
      'scale: $scale, rotation: $rotation, opacity: $opacity, blur: $blur)';
}
