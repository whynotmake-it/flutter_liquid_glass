import 'dart:math' as math;
import 'dart:ui' show Color, clampDouble;

import 'package:flutter/foundation.dart';

/// A point of a [BlurRecipe]'s ramp: the blur's `strength` at `depth`
/// logical pixels inside the edge.
typedef BlurStop = ({double depth, double strength});

/// How glass blurs what it shows, by depth from its edge.
///
/// The blur is [radius] times a strength that runs piecewise linearly
/// through [stops], ordered from the deepest to the edge and beyond it into
/// the edge's antialiased fringe. A control's glass shows what lies under it
/// sharp inside and blurs it at the rim; a panel's blurs it inside too.
///
/// [radius] is in the law's own units of blur, each [unit] logical pixels
/// of a Gaussian's sigma: iOS's blur reads a pyramid of smaller copies,
/// over which its unit comes to more than a pixel.
@immutable
final class BlurRecipe {
  /// A blur of [radius] in [unit]s by the ramp [stops], reading [margin]
  /// past the glass from a capture at [captureShare].
  const BlurRecipe({
    required this.radius,
    required this.unit,
    required this.stops,
    this.margin,
    this.captureShare,
  });

  /// The widest blur, in [unit]s.
  final double radius;

  /// The logical pixels of a Gaussian's sigma one unit of [radius] comes to.
  final double unit;

  /// The ramp of the blur's strength, four stops from the deepest.
  final List<BlurStop> stops;

  /// Whether the blur grows or fades between the shape's middle, where the
  /// deepest stop lies, and the stop past it: then it reads how deep every
  /// pixel of the glass lies, however far from the edge.
  bool get variesWithDepth => stops[0].strength != stops[1].strength;

  /// How far past the glass, in logical pixels, the blur reads what lies
  /// under it: iOS's capture margin, past which iOS's blur reads the
  /// capture's edge. Null where the blur reads as far as it reaches, as a
  /// blur the settings give does.
  final double? margin;

  /// How many of the screen's pixels along each side iOS averages into one
  /// pixel of its capture of what lies under the glass, the inverse of its
  /// capture scale: the copy is drawn at least that coarse. Null where the
  /// renderer picks the copy's pixels from the blur alone: outside Reduce
  /// Transparency, where it does not follow iOS's scale yet (1/2 to 1/8 by
  /// size and slider).
  final int? captureShare;

  @override
  bool operator ==(Object other) =>
      other is BlurRecipe &&
      other.radius == radius &&
      other.unit == unit &&
      other.margin == margin &&
      other.captureShare == captureShare &&
      listEquals(other.stops, stops);

  @override
  int get hashCode =>
      Object.hash(radius, unit, margin, captureShare, Object.hashAll(stops));

  @override
  String toString() =>
      'BlurRecipe($radius x $unit, $stops'
      '${margin == null ? '' : ', margin $margin'}'
      '${captureShare == null ? '' : ', captureShare $captureShare'})';
}

/// A wide blur of what lies under the glass, mixed into what it shows.
///
/// Every channel moves to the wide blur by [lighten] where the blur is
/// lighter and by [darken] where it is darker, and the wide blur then
/// covers the result by [cover]. Light glass lightens, dark glass darkens,
/// and the Liquid Glass slider covers. [radius] is in [unit]s, as a
/// [BlurRecipe]'s.
@immutable
final class BlurFillRecipe {
  /// A blur fill of [radius] in [unit]s mixed in by [lighten], [darken] and
  /// [cover].
  const BlurFillRecipe({
    required this.radius,
    required this.unit,
    required this.lighten,
    required this.darken,
    required this.cover,
  });

  /// No blur fill.
  static const none = BlurFillRecipe(
    radius: 0,
    unit: 1,
    lighten: 0,
    darken: 0,
    cover: 0,
  );

  /// How wide the blur is, in [unit]s.
  final double radius;

  /// The logical pixels of a Gaussian's sigma one unit of [radius] comes to.
  final double unit;

  /// How far a channel moves to the blur where the blur is lighter.
  final double lighten;

  /// How far a channel moves to the blur where the blur is darker.
  final double darken;

  /// How far the blur covers what the glass shows.
  final double cover;

  @override
  bool operator ==(Object other) =>
      other is BlurFillRecipe &&
      other.radius == radius &&
      other.unit == unit &&
      other.lighten == lighten &&
      other.darken == darken &&
      other.cover == cover;

  @override
  int get hashCode => Object.hash(radius, unit, lighten, darken, cover);

  @override
  String toString() =>
      'BlurFillRecipe($radius x $unit, lighten: $lighten, darken: $darken, '
      'cover: $cover)';
}

/// The colour of glass's face, applied to what it shows on sRGB-encoded
/// values with Rec. 709 luma weights.
///
/// First the luma rolls off toward [maxLuma] near white (dimming the
/// brightest and saturating them a little). Then the luma maps from 0..1 to
/// [black]..[white], the chroma is multiplied by [saturation], and [fill]
/// lies over the result.
@immutable
final class FaceRecipe {
  /// A face of the given levels, saturation, fill and roll-off.
  const FaceRecipe({
    required this.black,
    required this.white,
    required this.saturation,
    required this.fill,
    required this.maxLuma,
  });

  /// Where the face maps black.
  final double black;

  /// Where the face maps white.
  final double white;

  /// How much the face multiplies the chroma.
  final double saturation;

  /// The colour that lies over the face.
  final Color fill;

  /// The luma the face rolls off toward, as on a display with headroom
  /// above white such as an iPhone's; 0 rolls nothing off.
  final double maxLuma;

  /// How much of a colour's luma the face takes away per unit of luma, from
  /// [maxLuma]: what it keeps of luma `y` is `1 - y * rollOff`.
  double get rollOff => maxLuma <= 0 ? 0 : 1 - clampDouble(maxLuma, 0, 1);

  @override
  bool operator ==(Object other) =>
      other is FaceRecipe &&
      other.black == black &&
      other.white == white &&
      other.saturation == saturation &&
      other.fill == fill &&
      other.maxLuma == maxLuma;

  @override
  int get hashCode => Object.hash(black, white, saturation, fill, maxLuma);

  @override
  String toString() =>
      'FaceRecipe($black..$white, saturation: $saturation, fill: $fill, '
      'maxLuma: $maxLuma)';
}

/// A veil laid over large glass's face, where iOS shows a wide blur of what
/// lies just outside the glass.
///
/// The veil is what the glass shows, mapped through levels
/// [black]..[white] and [saturation]. It covers the face by [opacity],
/// weighted by the face's luma where [onBright] is 1 and by its darkness
/// where it is 0.
@immutable
final class BleedRecipe {
  /// A bleed of the given levels and weight.
  const BleedRecipe({
    required this.opacity,
    required this.black,
    required this.white,
    required this.saturation,
    required this.onBright,
  });

  /// No bleed.
  static const none = BleedRecipe(
    opacity: 0,
    black: 0,
    white: 1,
    saturation: 1,
    onBright: 1,
  );

  /// How strongly the veil covers the face.
  final double opacity;

  /// Where the veil maps black.
  final double black;

  /// Where the veil maps white.
  final double white;

  /// How much the veil multiplies the chroma.
  final double saturation;

  /// Whether the veil shows where the face is bright (1) or dark (0).
  final double onBright;

  @override
  bool operator ==(Object other) =>
      other is BleedRecipe &&
      other.opacity == opacity &&
      other.black == black &&
      other.white == white &&
      other.saturation == saturation &&
      other.onBright == onBright;

  @override
  int get hashCode => Object.hash(opacity, black, white, saturation, onBright);

  @override
  String toString() =>
      'BleedRecipe(opacity: $opacity, $black..$white, '
      'saturation: $saturation, onBright: $onBright)';
}

/// The shadow glass casts below itself.
///
/// [color] at [opacity], [offset] logical pixels down, fading as a Gaussian
/// of sigma `radius / sqrt 2` from the glass's outline.
@immutable
final class DropShadowRecipe {
  /// A shadow of [radius] and [opacity].
  const DropShadowRecipe({
    required this.radius,
    required this.opacity,
    this.offset = 8,
    this.color = const Color.from(alpha: 0.3, red: 0, green: 0, blue: 0),
  });

  /// How soft the shadow is, in logical pixels.
  final double radius;

  /// How strongly the shadow shows [color].
  final double opacity;

  /// How far down the shadow lies, in logical pixels.
  final double offset;

  /// The shadow's own colour.
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is DropShadowRecipe &&
      other.radius == radius &&
      other.opacity == opacity &&
      other.offset == offset &&
      other.color == color;

  @override
  int get hashCode => Object.hash(radius, opacity, offset, color);

  @override
  String toString() =>
      'DropShadowRecipe($radius, opacity: $opacity, offset: $offset, '
      'color: $color)';
}

/// A soft dark band glass draws inside its top edge.
///
/// A band [strokeWidth] logical pixels wide inside the glass's outline moved
/// [offset] down, blurred with a sigma of [blurRadius], black at [opacity],
/// kept inside the glass.
@immutable
final class RingShadowRecipe {
  /// A ring shadow of the given opacity, offset, width and blur.
  const RingShadowRecipe({
    required this.opacity,
    required this.offset,
    required this.strokeWidth,
    required this.blurRadius,
  });

  /// No ring shadow.
  static const none = RingShadowRecipe(
    opacity: 0,
    offset: 0,
    strokeWidth: 0,
    blurRadius: 0,
  );

  /// How dark the band gets.
  final double opacity;

  /// How far down the outline the band follows is moved.
  final double offset;

  /// How wide the band is.
  final double strokeWidth;

  /// How soft the band is.
  final double blurRadius;

  /// Whether the band shows.
  bool get draws => opacity > 0 && blurRadius > 0;

  @override
  bool operator ==(Object other) =>
      other is RingShadowRecipe &&
      other.opacity == opacity &&
      other.offset == offset &&
      other.strokeWidth == strokeWidth &&
      other.blurRadius == blurRadius;

  @override
  int get hashCode => Object.hash(opacity, offset, strokeWidth, blurRadius);

  @override
  String toString() =>
      'RingShadowRecipe($opacity, offset: $offset, stroke: $strokeWidth, '
      'blur: $blurRadius)';
}

/// The dark line at glass's edge, iOS 27's dark specular.
///
/// A band [width] logical pixels wide whose outer end lies [outset] past the
/// edge darkens what lies there by [amount], biased toward the colour by
/// [colorBias], darkest at its outer end. It is strongest where the edge runs
/// across the vertical light axis and fades over [spread] radians of the
/// edge's direction.
@immutable
final class DarkSpecularRecipe {
  /// A dark specular of the given amount, band and spread.
  const DarkSpecularRecipe({
    required this.amount,
    required this.width,
    required this.outset,
    required this.colorBias,
    required this.spread,
  });

  /// How much the band darkens.
  final double amount;

  /// How wide the band is.
  final double width;

  /// How far past the edge the band's outer end lies: [width] for a band
  /// wholly outside the glass, less for one that starts inside it.
  final double outset;

  /// How far the band keeps the colour it darkens.
  final double colorBias;

  /// Over how many radians of the edge's direction the band fades: as on a
  /// display with headroom above white for resting glass, and as a
  /// screenshot shows it for a lifted lens, the one spread measured there.
  final double spread;

  /// Whether the band shows.
  bool get draws => amount > 0 && width > 0;

  /// How far past the edge the band reaches, in logical pixels.
  double get reach => draws ? outset : 0;

  /// How far inside the edge the band starts, in logical pixels.
  double get inset => draws ? math.max(width - outset, 0) : 0;

  @override
  bool operator ==(Object other) =>
      other is DarkSpecularRecipe &&
      other.amount == amount &&
      other.width == width &&
      other.outset == outset &&
      other.colorBias == colorBias &&
      other.spread == spread;

  @override
  int get hashCode => Object.hash(amount, width, outset, colorBias, spread);

  @override
  String toString() =>
      'DarkSpecularRecipe($amount, width: $width, outset: $outset, '
      'bias: $colorBias, spread: $spread)';
}

/// The lit rim of glass: a mask from the edge that brightens and saturates
/// what lies under it, not white paint.
///
/// Two lights on the vertical axis, one above and one below, light a line
/// [width] logical pixels wide at the edge and a diffuse glow
/// [diffuseWidth] wide, over [spread] radians of the edge's direction
/// ([diffuseSpread] of it for the glow), shaped by [curvature], each light
/// `rimLightAmount` strong and the glow [diffuseAmount] of that. Under
/// the mask, at
/// [opacity], what the glass shows is moved toward itself mapped through
/// levels [black]..[white] and [saturation]; the line and the glow add up,
/// so near the edge the mask passes 1 and the glass shows brighter than the
/// mapping, as iOS draws it.
@immutable
final class RimHighlightRecipe {
  /// A rim highlight of the given mask and brightening.
  const RimHighlightRecipe({
    required this.width,
    required this.diffuseWidth,
    required this.diffuseAmount,
    required this.diffuseSpread,
    required this.spread,
    required this.curvature,
    required this.opacity,
    required this.black,
    required this.white,
    required this.saturation,
  });

  /// How wide the lit line is.
  final double width;

  /// How wide the diffuse glow is.
  final double diffuseWidth;

  /// How strong the diffuse glow is, against the line.
  final double diffuseAmount;

  /// The part of [spread] the diffuse glow lights.
  final double diffuseSpread;

  /// Over how many radians of the edge's direction a light reaches.
  final double spread;

  /// How the light falls off along the edge.
  final double curvature;

  /// How strongly the mask brightens.
  final double opacity;

  /// Where the brightening maps black.
  final double black;

  /// Where the brightening maps white.
  final double white;

  /// How much the brightening multiplies the chroma.
  final double saturation;

  /// Whether the light shows.
  bool get draws => opacity > 0;

  @override
  bool operator ==(Object other) =>
      other is RimHighlightRecipe &&
      other.width == width &&
      other.diffuseWidth == diffuseWidth &&
      other.diffuseAmount == diffuseAmount &&
      other.diffuseSpread == diffuseSpread &&
      other.spread == spread &&
      other.curvature == curvature &&
      other.opacity == opacity &&
      other.black == black &&
      other.white == white &&
      other.saturation == saturation;

  @override
  int get hashCode => Object.hash(
    width,
    diffuseWidth,
    diffuseAmount,
    diffuseSpread,
    spread,
    curvature,
    opacity,
    black,
    white,
    saturation,
  );

  @override
  String toString() =>
      'RimHighlightRecipe(width: $width, diffuse: $diffuseWidth x '
      '$diffuseAmount, spread: $spread, curvature: $curvature, '
      'opacity: $opacity, $black..$white, saturation: $saturation)';
}
