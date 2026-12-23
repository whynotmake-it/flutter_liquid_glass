import 'package:apple_liquid_glass/src/foundation/body.dart';
import 'package:apple_liquid_glass/src/foundation/outline.dart';
import 'package:apple_liquid_glass/src/foundation/touch_glow.dart';
import 'package:flutter/widgets.dart';

/// One frame of one glass surface: where its body is drawn, how far it is
/// lifted, the tint it turns to and how a touch lights it.
///
/// A frame is what a control's motion produces; how the body looks at that
/// lift and tint (its optics, frost, fill and shadows) is the renderer's.
/// Renderers apply [rect], [scaleX] and [scaleY] at paint, so a frame never
/// lays anything out, and the surface's content moves and scales with the
/// body.
///
/// See also:
///
///  * [GlassBody], where a frame draws its body in a box.
///  * [GlassTouchGlow], the glow a finger raises on it.
///  * `GlassSurface.live`, the surface that follows frames.
@immutable
final class const GlassFrame({
  /// The outline of the body.
  final LiquidShape shape = LiquidRoundedSuperellipse.capsule,

  /// Where the body is drawn in the box the surface was laid out in, or null to
  /// fill that box.
  ///
  /// Hit testing keeps that box, as UIKit hit-tests a view's model rather than
  /// its presentation.
  final Rect? rect,

  /// The horizontal scale of the body and its content about the center of
  /// [rect].
  final double scaleX = 1,

  /// The vertical scale of the body and its content about the center of
  /// [rect].
  final double scaleY = 1,

  /// The size the body rests at while [rect] and the scale carry it there
  /// or away, or null for the size of the box the surface was laid out in:
  /// an island growing out of a neighbour or shrinking into one rests at its
  /// laid out size throughout. A body drawn in a box that is not its own, as
  /// a leaving island's is, says the size it rests at.
  ///
  /// Its container sizes the lens and blur of all its glass by the bodies'
  /// resting sizes, as iOS 27 sizes a container's recipe by its elements'
  /// frames, so a body that grows into place or leaves moves no other glass.
  final Size? restingSize,

  /// A color, already resolved for the context, that the body draws in
  /// place of its glass's tint in this frame, or null to keep it: a
  /// switch's track turning on.
  final Color? tint,

  /// How much of [tint] the body takes in place of its glass's own look,
  /// 0 none to 1 all: a body that crosses from a tinted source into its
  /// own glass, as a tinted button's glass grows into its menu.
  final double tintAmount = 1,

  /// How far a lens or knob is lifted, 0 resting and 1 lifted: a resting one is
  /// an opaque platter, a lifted one clear glass.
  ///
  /// Other roles ignore it.
  final double lift = 0,

  /// The glow a finger raises on the body, in the body's own coordinates
  /// ([GlassBody]), or null for none.
  final GlassTouchGlow? glow,

  /// How present the body and its content are, 0 gone to 1 fully there:
  /// a body appearing or leaving in place fades its glass, refraction and
  /// lighting included, with its content.
  final double opacity = 1,

  /// The body's own edge when [shape] does not describe it, or null to draw
  /// [shape].
  ///
  /// With an outline, [shape] still rounds the corners of the box the outline
  /// spans for what a renderer cannot draw from the outline, and [rect],
  /// [scaleX] and [scaleY] keep their defaults. The content stays where the
  /// surface laid it out, cut to the outline.
  final GlassOutline? outline,

  /// Whether the body draws as a group of its own: it fuses with no other
  /// body of its group, as an island fuses with none while it materializes
  /// in or out.
  final bool apart = false,

  /// The sigma, in logical pixels, of a Gaussian blur over the body and its
  /// content together, 0 for none: a body appearing or leaving in place
  /// blurs as it fades. A body that blurs fuses with none of its group. In
  /// a group on liquid glass the blur falls on its content alone: its glass
  /// fades sharp on the group's layer, as a blur over one member's glass
  /// would cost that member a backdrop read of its own.
  final double blur = 0,

  /// The sigma, in logical pixels, of a Gaussian blur over the body's
  /// content alone, 0 for none: the glass stays as it is, in its group, as
  /// the content of an island blurs while it pulses for a neighbour.
  final double contentBlur = 0,
}) {
  /// Creates a frame of a body of [shape].
  this
    : assert(
        outline == null || (rect == null && scaleX == 1 && scaleY == 1),
        'An outline body is drawn where its path is.',
      ),
      assert(blur >= 0, 'A blur has no negative sigma.'),
      assert(contentBlur >= 0, 'A blur has no negative sigma.');

  /// Below this [lift] a lens or knob draws no glass.
  ///
  /// Above it the glass appears over the first quarter of the lift.
  /// An engineering default, not measured; a lens crossing it
  /// changes by at most 2% of its blend: invisible, NEAR.
  static const double restingLift = 0.005;

  static const double _glassLiftSpan = 0.25;

  /// Below this sigma, in logical pixels, a Gaussian blur draws nothing: at
  /// 3 device pixels a logical one it reaches 0.15 device pixels and moves
  /// a pixel beside a full-contrast edge by under half a level, invisible,
  /// NEAR. A spring easing a blur out spends its last frames there.
  static const double blurFloor = 0.05;

  /// The sigma a blur of [sigma] logical pixels draws with: none below
  /// [blurFloor], where a blur layer would draw nothing visible.
  static double visibleBlur(double sigma) => sigma < blurFloor ? 0 : sigma;

  /// How far a lens or knob lifted by [lift] has turned into glass, 0 an
  /// opaque platter to 1 all glass: the one curve every renderer and every
  /// control that draws under a lens follows.
  static double glassnessAt(double lift) =>
      lift <= restingLift ? 0 : (lift / _glassLiftSpan).clamp(0.0, 1.0);

  /// [opacity] as a renderer draws it, within 0 and 1: the spring that
  /// drives it may overshoot.
  double get drawnOpacity => opacity.clamp(0.0, 1.0);

  /// [tintAmount] as a renderer draws it, within 0 and 1.
  double get drawnTintAmount => tintAmount.clamp(0.0, 1.0);

  /// [lift] as a renderer draws it, within 0 and 1.
  double get drawnLift => lift.clamp(0.0, 1.0);

  /// How much of a lens's or knob's glass shows: how far its [lift] has
  /// turned it into glass ([glassnessAt]) times its [drawnOpacity].
  double get lensVisibility => glassnessAt(lift) * drawnOpacity;

  /// A copy of this frame with the given fields replaced.
  GlassFrame copyWith({
    LiquidShape? shape,
    Rect? rect,
    double? scaleX,
    double? scaleY,
    Size? restingSize,
    Color? tint,
    double? tintAmount,
    double? lift,
    GlassTouchGlow? glow,
    double? opacity,
    GlassOutline? outline,
    bool? apart,
    double? blur,
    double? contentBlur,
  }) => GlassFrame(
    shape: shape ?? this.shape,
    rect: rect ?? this.rect,
    scaleX: scaleX ?? this.scaleX,
    scaleY: scaleY ?? this.scaleY,
    restingSize: restingSize ?? this.restingSize,
    tint: tint ?? this.tint,
    tintAmount: tintAmount ?? this.tintAmount,
    lift: lift ?? this.lift,
    glow: glow ?? this.glow,
    opacity: opacity ?? this.opacity,
    outline: outline ?? this.outline,
    apart: apart ?? this.apart,
    blur: blur ?? this.blur,
    contentBlur: contentBlur ?? this.contentBlur,
  );

  /// The body before its scale, in the box the surface was laid out in, or
  /// null to fill the box.
  Rect? get bodyRect => outline?.bounds ?? rect;

  @override
  bool operator ==(Object other) =>
      other is GlassFrame &&
      other.shape == shape &&
      other.rect == rect &&
      other.scaleX == scaleX &&
      other.scaleY == scaleY &&
      other.restingSize == restingSize &&
      other.tint == tint &&
      other.tintAmount == tintAmount &&
      other.lift == lift &&
      other.glow == glow &&
      other.opacity == opacity &&
      other.outline == outline &&
      other.apart == apart &&
      other.blur == blur &&
      other.contentBlur == contentBlur;

  @override
  int get hashCode => Object.hash(
    shape,
    rect,
    scaleX,
    scaleY,
    restingSize,
    tint,
    tintAmount,
    lift,
    glow,
    opacity,
    outline,
    apart,
    blur,
    contentBlur,
  );

  @override
  String toString() =>
      'GlassFrame(shape: $shape, rect: $rect, scaleX: $scaleX, '
      'scaleY: $scaleY, restingSize: $restingSize, tint: $tint, '
      'tintAmount: $tintAmount, lift: $lift, glow: $glow, opacity: $opacity, '
      'outline: $outline, apart: $apart, blur: $blur, '
      'contentBlur: $contentBlur)';
}
