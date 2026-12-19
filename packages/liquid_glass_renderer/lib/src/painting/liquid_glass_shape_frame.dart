import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_body.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_glow.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_shape.dart';

/// One frame of a live `LiquidGlass`: its geometry, what is the shape's own
/// (its tint and how far it has materialized), and its glow. Its look is its
/// layer's.
///
/// [rect], [scaleX] and [scaleY] apply at paint: the glass moves, resizes
/// and scales without a layout, so a frame written after layout still draws
/// in that frame. The `LiquidGlass.child` keeps the size it was laid out at,
/// moves and scales with the glass and is clipped to its shape.
///
/// Compares by value: a frame equal to the last but for its geometry writes
/// only that.
@immutable
final class LiquidGlassShapeFrame {
  /// Describes one frame of a shape.
  const LiquidGlassShapeFrame({
    required this.shape,
    this.tint,
    this.visibility = 1,
    this.rect,
    this.scaleX = 1,
    this.scaleY = 1,
    this.restingSize,
    this.glow,
  });

  /// See `LiquidGlass.shape`.
  final LiquidShape shape;

  /// See `LiquidGlass.tint`.
  final Color? tint;

  /// How far the glass has materialized, from 0 (none of it) to 1, multiplied
  /// by the nearest `LiquidGlassVisibility`'s. Shapes of one layer that differ
  /// in it draw no glow.
  final double visibility;

  /// Where the shape is drawn in the box the `LiquidGlass` was laid out in,
  /// or null to fill that box. The child keeps the box's size and is drawn
  /// centered on this rect.
  final Rect? rect;

  /// The horizontal scale of the shape and its child about the center of
  /// [rect].
  final double scaleX;

  /// The vertical scale of the shape and its child about the center of
  /// [rect].
  final double scaleY;

  /// The size the shape rests at while [rect], [scaleX] and [scaleY] carry
  /// it there or away, or null for the size of the box it was laid out in:
  /// a shape growing out of a neighbour or shrinking into one rests at its
  /// laid out size throughout.
  ///
  /// In a `LiquidGlassBlendGroup` the lens of every other shape is sized by
  /// it, as iOS 27 sizes a container's recipe by its elements' frames: a
  /// shape that grows into place or leaves bends only its own glass.
  final Size? restingSize;

  /// The glow a finger raises on the glass, or null for none.
  ///
  /// A new glow changes only what the layer's final pass is given: no
  /// geometry is drawn again, and a layer whose retained filter reads the
  /// backdrop does not repaint. A layer lights one shape at a time.
  final LiquidGlassGlow? glow;

  /// Where this frame draws the body in a box of [boxSize].
  LiquidGlassBody bodyIn(Size boxSize) =>
      LiquidGlassBody(boxSize, rect: rect, scaleX: scaleX, scaleY: scaleY);

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassShapeFrame &&
      other.shape == shape &&
      other.tint == tint &&
      other.visibility == visibility &&
      other.rect == rect &&
      other.scaleX == scaleX &&
      other.scaleY == scaleY &&
      other.restingSize == restingSize &&
      other.glow == glow;

  @override
  int get hashCode => Object.hash(
    shape,
    tint,
    visibility,
    rect,
    scaleX,
    scaleY,
    restingSize,
    glow,
  );

  @override
  String toString() =>
      'LiquidGlassShapeFrame($shape'
      '${tint == null ? '' : ', tint: $tint'}'
      '${visibility == 1 ? '' : ', visibility: $visibility'}'
      '${rect == null ? '' : ', rect: $rect'}'
      '${scaleX == 1 && scaleY == 1 ? '' : ', scale: $scaleX x $scaleY'}'
      '${restingSize == null ? '' : ', resting: $restingSize'}'
      '${glow == null ? '' : ', glow: $glow'})';
}
