import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';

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
  /// [LiquidGlassDirectColorModel.vibrancy] directly, per channel, with no
  /// response to the backdrop or to the size of the glass, and lights its rim
  /// by the four strengths.
  ///
  /// The rim is a fit to iOS 27 captures, not the rim iOS 27 draws: a 1.2 pt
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

  /// The face of a held switch's knob or slider's thumb: the lens's, lifting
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

  /// The saturation of what the glass shows: `1` keeps it, `0` greys it.
  final double saturation;

  /// The gamma each channel of what the glass shows is raised to.
  final double transmissionGamma;

  /// How far the glass lifts the chroma of what it shows by the backdrop's.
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

  /// Whether this is a knob's or a thumb's face.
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

/// [model] as glass in [brightness], with Increase Contrast's face where
/// [highContrast] and the model has one, draws it.
@internal
GlassColorModel glassColorModelOf(
  LiquidGlassColorModel model, {
  required Brightness brightness,
  required bool highContrast,
}) => switch (model) {
  LiquidGlassDirectColorModel() => GlassColorModel.direct(
    brightness: brightness,
    saturation: model.saturation,
    transmissionGamma: model.transmissionGamma,
    vibrancy: model.vibrancy,
    glintStrength: model.glintStrength,
    contourStrength: model.contourStrength,
    contourDirectionality: model.contourDirectionality,
    bevelShadowStrength: model.bevelShadowStrength,
  ),
  LiquidGlassIos27ColorModel(clear: false) => GlassColorModel.ios27Regular(
    brightness: brightness,
    highContrast: highContrast,
  ),
  LiquidGlassIos27ColorModel(clear: true) => GlassColorModel.ios27Clear(
    brightness: brightness,
    highContrast: highContrast,
  ),
  LiquidGlassIos27LensColorModel(small: false) => GlassColorModel.ios27Lens(
    brightness: brightness,
  ),
  LiquidGlassIos27LensColorModel(small: true) => GlassColorModel.ios27SmallLens(
    brightness: brightness,
  ),
};
