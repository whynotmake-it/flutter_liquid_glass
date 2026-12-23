import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_measures.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';

GlassLook _regularOf(Brightness brightness) => switch (brightness) {
  Brightness.light => const Ios27RegularLook(
    brightness: Brightness.light,
  ),
  Brightness.dark => const Ios27RegularLook(
    brightness: Brightness.dark,
  ),
};

// iOS 27 glass of a variant, scheme, contrast and lift, as its laws give it
// at every size and slider position.
abstract base class _Ios27Look extends GlassLook {
  const _Ios27Look();

  GlassVariant get _variant;

  Brightness get _brightness;

  bool get _highContrast;

  GlassLift get _lift => GlassLift.resting;

  // Glass up to a control's side wears one recipe and glass from a panel's
  // another, so shapes that share a layer mostly share one; between the two
  // each size wears its own. From a panel's side on only the rim
  // highlight's spread still widens, by at most 3.3 degrees up to the
  // steady side, so such glass wears that one's: panels of one layer keep
  // one recipe slot and the shader of one look. A lifted lens wears one
  // recipe at every size.
  @override
  double wornSide(double shortSide) {
    if (_lift != GlassLift.resting) return recipeSizes.control;
    return shortSide >= ios27SizeRamp.panel
        ? recipeSizes.steady
        : math.max(shortSide, recipeSizes.control);
  }

  @override
  DropShadowRecipe dropShadowAt(double side) => ios27DropShadow(
    variant: _variant,
    brightness: _brightness,
    shortSide: side,
  );

  @override
  GlassRecipe recipeAt(double side, GlassSystem system) => ios27Recipe(
    variant: _variant,
    brightness: _brightness,
    shortSide: side,
    slider: system.slider,
    highContrast: _highContrast,
    reduceTransparency: system.reduceTransparency,
    lift: _lift,
  );

  @override
  TintLaw tintLaw({required bool greyTint}) => ios27TintLaw(
    dark: _variant == GlassVariant.regular && _brightness == Brightness.dark,
    grey: greyTint,
  );

  @override
  GlassLook get blursAs => this;

  // Under Reduce Transparency the deep blur of the recipe, as Impeller's
  // blur is asked for it; else the blur fitted to iOS 27 at a toolbar's
  // size, grown with the size and raised for the display (blurSigmaOf).
  @override
  double blurSigmaAt(
    double? side,
    GlassSystem system,
    double devicePixelRatio,
  ) => system.reduceTransparency
      ? _transparencyBlur(side)
      : blurSigmaOf(
          _toolbarBlur(system),
          fitted: true,
          devicePixelRatio: devicePixelRatio,
          shapeShortSide: side,
        );

  @override
  bool blursUnder(GlassSystem system) =>
      system.reduceTransparency || _toolbarBlur(system) > 0;

  double _toolbarBlur(GlassSystem system) => switch (_variant) {
    GlassVariant.regular => ios27RegularBlur(system.slider),
    GlassVariant.clear =>
      system.slider <= 0
          ? 0
          : math.max(minBlurSigma, ios27ClearBlur(system.slider)),
  };

  double _transparencyBlur(double? side) {
    final GlassRecipe(:blur) = ios27Recipe(
      variant: _variant,
      brightness: Brightness.light,
      shortSide: side ?? blurFitShortSides.toolbar,
      reduceTransparency: true,
    );
    return blur.radius *
        blur.stops.first.strength *
        blur.unit /
        ImpellerBlur.deliveredFraction;
  }

  // Brightness, regular or clear, the lens's lift, contrast and a grey
  // tint, then size.
  @override
  List<num> distance(WornLook worn, WornLook other) {
    final look = other.look;
    if (look is! _Ios27Look) return const [1, 1, 1, 2, double.infinity];
    return [
      if (look._brightness == _brightness) 0 else 1,
      if (look._variant == _variant) 0 else 1,
      if (look._lift == _lift) 0 else 1,
      (look._highContrast == _highContrast ? 0 : 1) +
          (other.greyTint == worn.greyTint ? 0 : 1),
      (other.side - worn.side).abs(),
    ];
  }
}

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
final class Ios27RegularLook extends _Ios27Look {
  /// Regular glass in [brightness], with [highContrast].
  const Ios27RegularLook({
    required this.brightness,
    this.highContrast = false,
  });

  /// The colour scheme of the glass.
  final Brightness brightness;

  /// Whether the glass takes the face of the Increase Contrast setting.
  final bool highContrast;

  @override
  GlassVariant get _variant => GlassVariant.regular;

  @override
  Brightness get _brightness => brightness;

  @override
  bool get _highContrast => highContrast;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Ios27RegularLook &&
          other.brightness == brightness &&
          other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(brightness, highContrast);

  @override
  String toString() =>
      'Ios27RegularLook(brightness: $brightness'
      '${highContrast ? ', highContrast: true' : ''})';
}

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
final class Ios27ClearLook extends _Ios27Look {
  /// Clear glass in [brightness], with [highContrast].
  const Ios27ClearLook({
    required this.brightness,
    this.highContrast = false,
  });

  /// The colour scheme of the glass, which only Reduce Transparency's fill
  /// reads.
  final Brightness brightness;

  /// Whether the glass takes the face of the Increase Contrast setting.
  final bool highContrast;

  @override
  GlassVariant get _variant => GlassVariant.clear;

  @override
  Brightness get _brightness => brightness;

  @override
  bool get _highContrast => highContrast;

  @override
  bool operator ==(Object other) =>
      other is Ios27ClearLook &&
      other.brightness == brightness &&
      other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(Ios27ClearLook, brightness, highContrast);

  @override
  String toString() =>
      'Ios27ClearLook(brightness: $brightness'
      '${highContrast ? ', highContrast: true' : ''})';
}

/// The lens iOS 27 lifts out of a held control over its selection, as a
/// tab bar's or a segmented control's, in [brightness].
///
/// Its face changes no colour, its rim highlight is resting regular glass's
/// and its dark specular is its own, darker and reaching a third of a point
/// into the glass. It blurs and fills what it shows as regular glass of
/// [brightness] does. Its ring and drop shadows are the widget's to draw.
/// It is the look of a lens held on iOS 27.2.1, the same from 37 to 70
/// points, so glass of every size wears one look.
final class Ios27LensLook extends _Ios27Look {
  /// The lens over a selection in [brightness].
  const Ios27LensLook({required this.brightness}) : small = false;

  /// The lens of a held switch's or slider's thumb in [brightness]:
  /// [Ios27LensLook.new] whose face lifts black to a tenth of
  /// white and leaves white where it is.
  const Ios27LensLook.small({required this.brightness}) : small = true;

  /// The colour scheme of the glass, whose blur and fill it takes.
  final Brightness brightness;

  /// Whether the lens is a switch's or a slider's thumb, whose face lifts
  /// black.
  final bool small;

  @override
  GlassVariant get _variant => GlassVariant.regular;

  @override
  Brightness get _brightness => brightness;

  @override
  bool get _highContrast => false;

  @override
  GlassLift get _lift => small ? GlassLift.smallLens : GlassLift.lens;

  // A lifted lens blurs as the regular glass it rests as.
  @override
  GlassLook get blursAs => _regularOf(brightness);

  @override
  bool operator ==(Object other) =>
      other is Ios27LensLook &&
      other.brightness == brightness &&
      other.small == small;

  @override
  int get hashCode => Object.hash(Ios27LensLook, brightness, small);

  @override
  String toString() =>
      'Ios27LensLook${small ? '.small' : ''}(brightness: $brightness)';
}

/// The text loupe iOS 27 raises over a caret, in [brightness]
/// (`LiquidGlassSettings.ios27Loupe`).
///
/// Its face lifts white by 3 % in the light appearance and black to 6 % in
/// the dark one and changes no other colour. It draws a ring shadow, the
/// lifted lenses' dark specular and a rim highlight 80 degrees wide and more
/// saturated than resting glass's. It neither blurs nor fills what it shows
/// and casts no shadow. Increase Contrast and Reduce Transparency leave it
/// as it is. It is the look of the loupe on iOS 27.2, which always wears its
/// open size.
final class Ios27LoupeLook extends _Ios27Look {
  /// The loupe in [brightness].
  const Ios27LoupeLook({required this.brightness});

  /// The colour scheme of the glass.
  final Brightness brightness;

  @override
  GlassVariant get _variant => GlassVariant.clear;

  @override
  Brightness get _brightness => brightness;

  @override
  bool get _highContrast => false;

  @override
  GlassLift get _lift => GlassLift.loupe;

  @override
  double blurSigmaAt(
    double? side,
    GlassSystem system,
    double devicePixelRatio,
  ) => 0;

  @override
  bool blursUnder(GlassSystem system) => false;

  @override
  bool operator ==(Object other) =>
      other is Ios27LoupeLook && other.brightness == brightness;

  @override
  int get hashCode => Object.hash(Ios27LoupeLook, brightness);

  @override
  String toString() => 'Ios27LoupeLook(brightness: $brightness)';
}
