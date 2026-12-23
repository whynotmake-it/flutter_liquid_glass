import 'package:flutter/foundation.dart';

/// The face and rim of custom glass (`LiquidGlassSettings.custom`).
///
/// iOS 27 glass takes its face from its kind
/// (`LiquidGlassSettings.ios27Regular` and the others); a color model is for
/// glass of your own: the direct model, or an iOS 27 face under optics iOS
/// does not draw it with.
///
/// None carries brightness or contrast: those are the system's, from the
/// nearest `LiquidGlassTheme`, so a face never disagrees with its
/// neighbours'. Each shape wears the face at its own short side.
@immutable
sealed class LiquidGlassColorModel {
  const LiquidGlassColorModel._();

  /// Applies the tint, [LiquidGlassDirectColorModel.saturation],
  /// [LiquidGlassDirectColorModel.transmissionGamma] and
  /// [LiquidGlassDirectColorModel.vibrancy] directly to each pixel of what the
  /// glass shows, the same at every size of the glass, and lights its rim by
  /// the four strengths.
  ///
  /// The rim is fitted to iOS 27's, not the rim iOS 27 draws: a 1.2 pt
  /// glint on both walls along the light axis, a 0.75 pt dark contour outside
  /// the silhouette that concentrates where the glint fades, and a faint inner
  /// shadow cast by the rim. A strength left null is regular glass's in the
  /// theme's brightness; dark glass's contour is stronger and vanishes where
  /// the normal faces the light axis. With no fixed blur the glass blurs and
  /// fills what it shows as regular glass does.
  const factory LiquidGlassColorModel.direct({
    double saturation,
    double transmissionGamma,
    double vibrancy,
    double? glintStrength,
    double? contourStrength,
    double? contourDirectionality,
    double? bevelShadowStrength,
  }) = LiquidGlassDirectColorModel._;

  /// The face of iOS 27 regular glass (`Glass.regular`), which follows the
  /// size of the glass, the Liquid Glass slider and Increase Contrast.
  const factory LiquidGlassColorModel.ios27Regular() =
      LiquidGlassIos27ColorModel._regular;

  /// The face of iOS 27 `Glass.clear`, the same at every size and slider
  /// position.
  const factory LiquidGlassColorModel.ios27Clear() =
      LiquidGlassIos27ColorModel._clear;

  /// The face of the lens iOS 27 lifts out of a held tab bar or segmented
  /// control: it changes no colour, and its dark specular is its own.
  const factory LiquidGlassColorModel.ios27Lens() =
      LiquidGlassIos27LensColorModel._lens;

  /// The face of a held switch's or slider's thumb: the lens's, lifting
  /// black to a tenth of white.
  const factory LiquidGlassColorModel.ios27SmallLens() =
      LiquidGlassIos27LensColorModel._small;
}

/// The [LiquidGlassColorModel] that applies its numbers directly
/// ([LiquidGlassColorModel.direct]).
final class LiquidGlassDirectColorModel extends LiquidGlassColorModel {
  const LiquidGlassDirectColorModel._({
    this.saturation = 1,
    this.transmissionGamma = 1,
    this.vibrancy = 0,
    this.glintStrength,
    this.contourStrength,
    this.contourDirectionality,
    this.bevelShadowStrength,
  }) : super._();

  /// The saturation of what the glass shows: `1` keeps a muted color, `0`
  /// greys it.
  ///
  /// Full glass adds up to 0.4 to it for vivid colors: `1` makes them more
  /// vivid, and `0` leaves them some color. Fake glass applies it as given.
  final double saturation;

  /// The gamma each channel of what the glass shows is raised to.
  final double transmissionGamma;

  /// How far full glass brightens the colorful parts of what it shows: every
  /// channel rises by this times the difference between the pixel's highest
  /// and lowest channel, so greys stay as they are.
  ///
  /// Fake glass ignores it.
  final double vibrancy;

  /// The strength of the glint, or null for regular glass's.
  final double? glintStrength;

  /// The strength of the dark contour, or null for regular glass's in the
  /// theme's brightness.
  final double? contourStrength;

  /// How far the contour follows the light axis, or null for regular glass's
  /// in the theme's brightness.
  final double? contourDirectionality;

  /// The strength of the inner shadow the rim casts, or null for regular
  /// glass's.
  final double? bevelShadowStrength;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiquidGlassDirectColorModel &&
          other.saturation == saturation &&
          other.transmissionGamma == transmissionGamma &&
          other.vibrancy == vibrancy &&
          other.glintStrength == glintStrength &&
          other.contourStrength == contourStrength &&
          other.contourDirectionality == contourDirectionality &&
          other.bevelShadowStrength == bevelShadowStrength;

  @override
  int get hashCode => Object.hash(
    saturation,
    transmissionGamma,
    vibrancy,
    glintStrength,
    contourStrength,
    contourDirectionality,
    bevelShadowStrength,
  );

  @override
  String toString() =>
      'LiquidGlassColorModel.direct(saturation: $saturation, '
      'transmissionGamma: $transmissionGamma, vibrancy: $vibrancy'
      '${glintStrength == null ? '' : ', glintStrength: $glintStrength'}'
      '${contourStrength == null ? '' : ', contourStrength: $contourStrength'}'
      '${contourDirectionality == null ? '' : ', contourDirectionality: '
                '$contourDirectionality'}'
      '${bevelShadowStrength == null ? '' : ', bevelShadowStrength: '
                '$bevelShadowStrength'})';
}

/// The face of iOS 27 regular or clear glass
/// ([LiquidGlassColorModel.ios27Regular], [LiquidGlassColorModel.ios27Clear]).
final class LiquidGlassIos27ColorModel extends LiquidGlassColorModel {
  const LiquidGlassIos27ColorModel._regular() : clear = false, super._();

  const LiquidGlassIos27ColorModel._clear() : clear = true, super._();

  /// Whether this is the clear face.
  final bool clear;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassIos27ColorModel && other.clear == clear;

  @override
  int get hashCode => Object.hash(LiquidGlassIos27ColorModel, clear);

  @override
  String toString() =>
      'LiquidGlassColorModel.${clear ? 'ios27Clear' : 'ios27Regular'}()';
}

/// The face of a lens iOS 27 lifts out of a held control
/// ([LiquidGlassColorModel.ios27Lens], [LiquidGlassColorModel.ios27SmallLens]).
final class LiquidGlassIos27LensColorModel extends LiquidGlassColorModel {
  const LiquidGlassIos27LensColorModel._lens() : small = false, super._();

  const LiquidGlassIos27LensColorModel._small() : small = true, super._();

  /// Whether this is the face of a switch's or a slider's thumb.
  final bool small;

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassIos27LensColorModel && other.small == small;

  @override
  int get hashCode => Object.hash(LiquidGlassIos27LensColorModel, small);

  @override
  String toString() =>
      'LiquidGlassColorModel.${small ? 'ios27SmallLens' : 'ios27Lens'}()';
}
