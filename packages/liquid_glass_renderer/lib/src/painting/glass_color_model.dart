import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';

/// Flutter's 4x5 color matrix that sets [saturation] on the luminance glass
/// shades by ([lumaWeights]), then scales each color channel by [gain],
/// adds [bias] (a fraction of full intensity) and takes [alpha] as the alpha.
@internal
List<double> saturationMatrix(
  double saturation, {
  double gain = 1,
  double bias = 0,
  double alpha = 1,
}) {
  final (lr, lg, lb) = lumaWeights;
  final s = saturation;
  final o = bias * 255;
  double at(double weight, {bool own = false}) =>
      (weight * (1 - s) + (own ? s : 0)) * gain;
  return [
    at(lr, own: true), at(lg), at(lb), 0, o, //
    at(lr), at(lg, own: true), at(lb), 0, o, //
    at(lr), at(lg), at(lb, own: true), 0, o, //
    0, 0, 0, alpha, 0,
  ];
}

/// How glass combines its tint with the backdrop it shows through.
///
/// A model is either the direct one ([GlassColorModel.direct]), which
/// applies saturation, gamma and vibrancy per channel and adds no material
/// of its own, or iOS 27's: [GlassColorModel.ios27Regular], whose face
/// follows the size of the shape that wears it,
/// [GlassColorModel.ios27Clear], and the lenses iOS lifts out of a held
/// control, [GlassColorModel.ios27Lens] and [GlassColorModel.ios27SmallLens].
/// The iOS 27 models draw the face iOS 27 gives its glass (`GlassRecipe`).
///
/// iOS gives glass a material by the shorter side of its shape. Up to 64
/// points regular glass is a control's: light glass lifts black to 40 %,
/// dark glass to 12.5 % and keeps 60 % of the backdrop's luminance. From 160
/// points it is a panel's: a veil pulls the bright parts of light glass
/// toward white and the dark parts of dark glass toward a dim grey, and dark
/// glass keeps 45 % of the luminance. Between the two every part grows
/// linearly; dark glass reaches its cap on luminance at 104 points. Each
/// shape resolves this for itself, so shapes that share a layer do not
/// change each other's look.
@immutable
sealed class GlassColorModel {
  const GlassColorModel._();

  /// Applies the tint, [saturation], [transmissionGamma] and [vibrancy]
  /// directly, per channel, with no response to the backdrop or to the size
  /// of the glass, and lights its rim by [glintStrength], [contourStrength],
  /// [contourDirectionality] and [bevelShadowStrength].
  ///
  /// The rim is a fit to iOS 27 captures, not the rim iOS 27 draws, which
  /// the iOS 27 models light as their recipes say: a 1.2 pt glint on both
  /// walls along the light axis, a 0.75 pt dark contour outside the
  /// silhouette that concentrates where the glint fades, and a faint inner
  /// shadow cast by the rim. A strength left null is regular glass's in
  /// [brightness]; dark glass's contour is stronger and vanishes where the
  /// normal faces the light axis. The glass blurs and fills what it shows as
  /// regular glass of [brightness] does.
  ///
  /// The shapes of one layer light their rims alike, by the first direct
  /// model among them.
  const factory GlassColorModel.direct({
    required Brightness brightness,
    double saturation,
    double transmissionGamma,
    double vibrancy,
    double? glintStrength,
    double? contourStrength,
    double? contourDirectionality,
    double? bevelShadowStrength,
  }) = GlassDirectColorModel._;

  /// The iOS 27 regular material (`Glass.regular`) in [brightness], which
  /// follows the size of the glass and the Liquid Glass slider.
  ///
  /// Along the slider a fill covers more of the face: white on light glass,
  /// grey on dark glass. A tint runs from a darker tone of itself over a
  /// black face to itself over a white one on light glass, and between two
  /// tones close to itself on dark glass; a grey tint follows another law
  /// than a color.
  ///
  /// The face agrees with captures of native iOS 27 glass over plain colors
  /// within a level out of 255. Approximation: the tones of a color are
  /// exact for fully saturated colors and up to 0.12 off the darker tone of
  /// a pale one.
  ///
  /// With [highContrast], the face iOS 27 gives glass under the
  /// Increase Contrast setting: less saturated, light glass lifts black
  /// further under a more opaque white fill, dark glass caps its brightest
  /// parts at a dark grey. The setting comes from the platform
  /// (`MediaQuery.highContrastOf` on iOS); this model never reads it.
  const factory GlassColorModel.ios27Regular({
    required Brightness brightness,
    bool highContrast,
  }) = GlassIos27RegularColorModel._;

  /// iOS 27 `Glass.clear` in [brightness], identical in light and dark
  /// appearance and at every size and slider position but under Reduce
  /// Transparency, whose fill is a quarter of white in light and of black in
  /// dark (`GlassOptics.reduceTransparency`).
  ///
  /// Clear glass lifts black to 12.5 %, takes white to 108 % and passes
  /// chroma through at 1.06, as on iOS 27. It takes
  /// the tint tones of light glass in both appearances, and its glint
  /// brightens its own face rather than pulling toward a fixed bright
  /// target.
  ///
  /// With [highContrast], clear glass darkens its face under a black
  /// fill and dims its rim highlight, as under iOS 27's Increase Contrast
  /// setting.
  const factory GlassColorModel.ios27Clear({
    required Brightness brightness,
    bool highContrast,
  }) = GlassIos27ClearColorModel._;

  /// The lens iOS 27 lifts out of a held control over its selection, as a
  /// tab bar's or a segmented control's, in [brightness].
  ///
  /// Its face changes no colour, its rim highlight is resting regular glass's
  /// and its dark specular is its own, darker and reaching a third of a point
  /// into the glass. It blurs and fills what it shows as regular glass of
  /// [brightness] does. Its ring and drop shadows are the widget's to draw.
  /// It is the look of a lens held on iOS 27.2.1, the same from 37 to 70
  /// points, so glass of every size wears one look.
  const factory GlassColorModel.ios27Lens({
    required Brightness brightness,
  }) = GlassIos27LensColorModel._;

  /// The lens of a held switch's knob or slider's thumb in [brightness]:
  /// [GlassColorModel.ios27Lens] whose face lifts black to a tenth of
  /// white and leaves white where it is.
  const factory GlassColorModel.ios27SmallLens({
    required Brightness brightness,
  }) = GlassIos27LensColorModel._small;
}

/// The [GlassColorModel] that applies its numbers directly
/// ([GlassColorModel.direct]).
final class GlassDirectColorModel extends GlassColorModel {
  const GlassDirectColorModel._({
    required this.brightness,
    this.saturation = 1,
    this.transmissionGamma = 1,
    this.vibrancy = 0,
    double? glintStrength,
    double? contourStrength,
    double? contourDirectionality,
    double? bevelShadowStrength,
  }) : glintStrength = glintStrength ?? _regularGlintStrength,
       contourStrength =
           contourStrength ??
           (brightness == Brightness.dark
               ? _darkContourStrength
               : _lightContourStrength),
       contourDirectionality =
           contourDirectionality ??
           (brightness == Brightness.dark ? 1 : _lightContourDirectionality),
       bevelShadowStrength = bevelShadowStrength ?? _regularBevelShadowStrength,
       super._();

  static const double _regularGlintStrength = 0.6;
  static const double _lightContourStrength = 0.43;
  static const double _darkContourStrength = 0.88;
  static const double _lightContourDirectionality = 0.77;
  static const double _regularBevelShadowStrength = 0.036;

  /// Saturation applied to transmitted backdrop content.
  final double saturation;

  /// Display-referred transfer applied per channel to transmitted content.
  final double transmissionGamma;

  /// Backdrop-aware chroma lift.
  final double vibrancy;

  /// The scheme of the glass, whose rim and blur it takes.
  final Brightness brightness;

  /// Strength of the glint along the light axis.
  ///
  /// The glint recolors the face instead of adding white: it pulls the lit
  /// material toward a target brighter than SDR white carrying the face's own
  /// chroma amplified, so glass over color glints in that color. iOS 27
  /// glass glints at `0.6` in both schemes: the reference rim is a soft, low
  /// plateau, and higher values overexpose the first pixel inside the
  /// silhouette.
  final double glintStrength;

  /// Peak absorption of the dark contour just outside the silhouette, which
  /// is 0.75 logical pixels wide. `0` removes the contour.
  final double contourStrength;

  /// How strongly the contour concentrates where the glint fades.
  ///
  /// `0` darkens the whole silhouette evenly. `1` keeps the contour only where
  /// the normal is perpendicular to the light axis and removes it where the
  /// glint sits, as in iOS 27 dark mode.
  final double contourDirectionality;

  /// Fraction of the light transmitted through the glass that the inner
  /// shadow cast by the rim absorbs at its peak. The glass's own emission is
  /// not shaded. The shadow falls 6 pt below the lit top wall, stays at the
  /// rim on the sides and is absent at the bottom, as on iOS 27.
  final double bevelShadowStrength;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassDirectColorModel &&
          other.saturation == saturation &&
          other.transmissionGamma == transmissionGamma &&
          other.vibrancy == vibrancy &&
          other.brightness == brightness &&
          other.glintStrength == glintStrength &&
          other.contourStrength == contourStrength &&
          other.contourDirectionality == contourDirectionality &&
          other.bevelShadowStrength == bevelShadowStrength;

  @override
  int get hashCode => Object.hash(
    saturation,
    transmissionGamma,
    vibrancy,
    brightness,
    glintStrength,
    contourStrength,
    contourDirectionality,
    bevelShadowStrength,
  );

  @override
  String toString() =>
      'GlassColorModel.direct(saturation: $saturation, '
      'transmissionGamma: $transmissionGamma, vibrancy: $vibrancy, '
      'brightness: $brightness, glintStrength: $glintStrength, '
      'contourStrength: $contourStrength, '
      'contourDirectionality: $contourDirectionality, '
      'bevelShadowStrength: $bevelShadowStrength)';
}

/// The [GlassColorModel] of iOS 27 regular glass
/// ([GlassColorModel.ios27Regular]).
final class GlassIos27RegularColorModel extends GlassColorModel {
  const GlassIos27RegularColorModel._({
    required this.brightness,
    this.highContrast = false,
  }) : super._();

  /// The colour scheme of the glass.
  final Brightness brightness;

  /// Whether the glass takes the face of the Increase Contrast setting.
  final bool highContrast;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassIos27RegularColorModel &&
          other.brightness == brightness &&
          other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(brightness, highContrast);

  @override
  String toString() =>
      'GlassColorModel.ios27Regular(brightness: $brightness'
      '${highContrast ? ', highContrast: true' : ''})';
}

/// The [GlassColorModel] of iOS 27 clear glass
/// ([GlassColorModel.ios27Clear]).
final class GlassIos27ClearColorModel extends GlassColorModel {
  const GlassIos27ClearColorModel._({
    required this.brightness,
    this.highContrast = false,
  }) : super._();

  /// The colour scheme of the glass, which only Reduce Transparency's fill
  /// reads.
  final Brightness brightness;

  /// Whether the glass takes the face of the Increase Contrast setting.
  final bool highContrast;

  @override
  bool operator ==(Object other) =>
      other is GlassIos27ClearColorModel &&
      other.brightness == brightness &&
      other.highContrast == highContrast;

  @override
  int get hashCode =>
      Object.hash(GlassIos27ClearColorModel, brightness, highContrast);

  @override
  String toString() =>
      'GlassColorModel.ios27Clear(brightness: $brightness'
      '${highContrast ? ', highContrast: true' : ''})';
}

/// The [GlassColorModel] of a lens iOS 27 lifts out of a held control
/// ([GlassColorModel.ios27Lens], [GlassColorModel.ios27SmallLens]).
final class GlassIos27LensColorModel extends GlassColorModel {
  const GlassIos27LensColorModel._({required this.brightness})
    : small = false,
      super._();

  const GlassIos27LensColorModel._small({required this.brightness})
    : small = true,
      super._();

  /// The colour scheme of the glass, whose blur and fill it takes.
  final Brightness brightness;

  /// Whether the lens is a knob's or a thumb's, whose face lifts black.
  final bool small;

  @override
  bool operator ==(Object other) =>
      other is GlassIos27LensColorModel &&
      other.brightness == brightness &&
      other.small == small;

  @override
  int get hashCode => Object.hash(GlassIos27LensColorModel, brightness, small);

  @override
  String toString() =>
      'GlassColorModel.${small ? 'ios27SmallLens' : 'ios27Lens'}'
      '(brightness: $brightness)';
}
