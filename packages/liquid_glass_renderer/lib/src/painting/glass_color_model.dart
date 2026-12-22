import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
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
/// of its own, or a look ([GlassLook]), whose face, rim and blur follow the
/// size of the shape that wears it and the platform's settings: iOS 27's
/// regular and clear glass and the lenses it lifts out of a held control
/// (`Ios27RegularLook`, `Ios27ClearLook`, `Ios27LensLook`). Each shape
/// wears its look at its own size, so shapes that share a layer do not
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
  /// [blursAs] does, regular glass of [brightness] where a widget draws it.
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
    GlassLook? blursAs,
  }) = GlassDirectColorModel._;

  /// The look whose blur and fill glass of this model takes, or null for
  /// direct glass not yet given its platform's
  /// ([GlassDirectColorModel.blursAs]).
  GlassLook? get blursAs;
}

/// What glass wears at its size: a `look`, the `side` in points it wears it
/// at ([GlassLook.wornSide]), and whether its tint is a grey (`greyTint`),
/// which a look may tint by a law of its own. Glass that wears one look at
/// one side and tint law draws one recipe, so a worn look keys the final
/// shader's slots and the recipes' caches.
@internal
typedef WornLook = ({GlassLook look, double side, bool greyTint});

/// [side] without the rounding of the edges it was measured between.
///
/// Glass that moves is laid out between edges of a new place every frame, so
/// one size comes out with other last digits. A look, a blur and a shared
/// read are held by the size, which must not change with them. The step, about
/// a millionth of a pixel, is far above that rounding and far below a change
/// in any pixel.
@internal
double steadySide(double side) => (side * 1048576).roundToDouble() / 1048576;

/// A [GlassColorModel] whose face, rim and blur follow the size of the glass
/// that wears it and the platform's settings ([GlassSystem]).
///
/// Glass draws what its look answers at the side it wears it at
/// ([recipeAt]) and names no law of its own. Looks are const values: layers
/// compare appearances every frame, and a worn look keys the recipes'
/// caches.
abstract base class GlassLook extends GlassColorModel {
  /// A look.
  const GlassLook() : super._();

  @override
  GlassLook get blursAs;

  /// The shadow glass of this look casts where its shorter side is [side]
  /// points.
  DropShadowRecipe dropShadowAt(double side);

  /// The side, in points, at which glass whose shorter side is [shortSide]
  /// points wears this look: sizes that draw alike share one.
  double wornSide(double shortSide);

  /// What glass of this look draws worn at [side] points under [system].
  GlassRecipe recipeAt(double side, GlassSystem system);

  /// The law a tint of glass of this look follows, a grey tint's where
  /// [greyTint].
  TintLaw tintLaw({required bool greyTint});

  /// The one blur, in logical pixels, by which glass of this look blurs
  /// what it shows under [system] where a single blur stands in for its
  /// recipe's: at the shorter side [side] of its smallest shape (a
  /// toolbar's where none is known), on a display of [devicePixelRatio]
  /// device pixels per logical pixel.
  double blurSigmaAt(double? side, GlassSystem system, double devicePixelRatio);

  /// Whether glass of this look blurs at all under [system]: [blurSigmaAt]
  /// is above zero, at every size, exactly where this holds.
  bool blursUnder(GlassSystem system);

  /// How far glass wearing [other] looks from glass wearing [worn], one of
  /// this look, as entries compared one after another, what shows most
  /// first: glass past the final shader's slots draws with the slot nearest
  /// it.
  List<num> distance(WornLook worn, WornLook other);
}

/// A look that wears one [recipe] at every size and under every setting,
/// its tint following [tint].
@internal
final class FixedLook extends GlassLook {
  /// Glass that draws [recipe], its tint following [tint], casting
  /// [dropShadow].
  const FixedLook(
    this.recipe, {
    required this.tint,
    this.dropShadow = const DropShadowRecipe(radius: 0, opacity: 0),
  });

  /// What glass of this look draws.
  final GlassRecipe recipe;

  /// The law its tint follows, a grey tint's too.
  final TintLaw tint;

  /// The shadow it casts at every size.
  final DropShadowRecipe dropShadow;

  @override
  DropShadowRecipe dropShadowAt(double side) => dropShadow;

  @override
  GlassLook get blursAs => this;

  @override
  double wornSide(double shortSide) => 0;

  @override
  GlassRecipe recipeAt(double side, GlassSystem system) => recipe;

  @override
  TintLaw tintLaw({required bool greyTint}) => tint;

  @override
  double blurSigmaAt(
    double? side,
    GlassSystem system,
    double devicePixelRatio,
  ) =>
      recipe.blur.radius *
      recipe.blur.stops.first.strength *
      recipe.blur.unit /
      ImpellerBlur.deliveredFraction;

  @override
  bool blursUnder(GlassSystem system) => blurSigmaAt(null, system, 1) > 0;

  @override
  List<num> distance(WornLook worn, WornLook other) => [
    if (other.look == this) 0 else 1,
  ];

  @override
  bool operator ==(Object other) =>
      other is FixedLook &&
      other.recipe == recipe &&
      other.tint == tint &&
      other.dropShadow == dropShadow;

  @override
  int get hashCode => Object.hash(recipe, tint, dropShadow);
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
    this.blursAs,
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

  /// The look of its platform whose blur and fill the glass takes: regular
  /// glass of its scheme where the widget that draws it gives it one.
  @override
  final GlassLook? blursAs;

  /// This model, blurring as [look].
  GlassDirectColorModel blurringAs(GlassLook look) => GlassDirectColorModel._(
    brightness: brightness,
    saturation: saturation,
    transmissionGamma: transmissionGamma,
    vibrancy: vibrancy,
    glintStrength: glintStrength,
    contourStrength: contourStrength,
    contourDirectionality: contourDirectionality,
    bevelShadowStrength: bevelShadowStrength,
    blursAs: look,
  );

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
          other.bevelShadowStrength == bevelShadowStrength &&
          other.blursAs == blursAs;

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
    blursAs,
  );

  @override
  String toString() =>
      'GlassColorModel.direct(saturation: $saturation, '
      'transmissionGamma: $transmissionGamma, vibrancy: $vibrancy, '
      'brightness: $brightness, glintStrength: $glintStrength, '
      'contourStrength: $contourStrength, '
      'contourDirectionality: $contourDirectionality, '
      'bevelShadowStrength: $bevelShadowStrength, blursAs: $blursAs)';
}
