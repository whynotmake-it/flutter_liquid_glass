import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_lens.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_settings.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_theme_data.dart';
import 'package:liquid_glass_renderer/src/painting/resolved_glass.dart';

/// [settings] under [theme]: the one place a kind of glass meets the
/// system state, for real and fake glass alike.
@internal
ResolvedGlass resolveGlass(
  LiquidGlassSettings settings,
  LiquidGlassThemeData theme,
) {
  final brightness = theme.brightness ?? Brightness.light;
  final highContrast = theme.highContrast ?? false;
  final slider = theme.sliderPosition;
  final transparency = theme.reduceTransparency;
  return switch (settings) {
    LiquidGlassIos27Settings(clear: false, :final castsShadow) => (
      optics: GlassOptics.ios27Regular(
        sliderPosition: slider,
        reduceTransparency: transparency,
      ),
      lens: null,
      appearance: GlassAppearance(
        colorModel: Ios27RegularLook(
          brightness: brightness,
          highContrast: highContrast,
        ),
      ),
      shadows: castsShadow
          ? [
              ShapeShadow.look(
                Ios27RegularLook(brightness: brightness),
              ),
            ]
          : const [],
    ),
    LiquidGlassIos27Settings(clear: true) => (
      optics: GlassOptics.ios27Clear(
        sliderPosition: slider,
        reduceTransparency: transparency,
      ),
      lens: null,
      appearance: GlassAppearance(
        colorModel: Ios27ClearLook(
          brightness: brightness,
          highContrast: highContrast,
        ),
      ),
      shadows: const [],
    ),
    LiquidGlassIos27LensSettings(:final lift, :final small, :final pulls) =>
      _lens(
        GlassLensLaw(
          lift: lift,
          small: small,
          pulls: pulls,
          resting: GlassOptics.ios27Regular(
            sliderPosition: slider,
            reduceTransparency: transparency,
          ),
        ),
        brightness,
      ),
    LiquidGlassIos27LoupeSettings(:final open) => _loupe(
      GlassLoupeLaw(
        open: open,
        reduceTransparency: transparency,
        reduceMotion: theme.reduceMotion ?? false,
      ),
      brightness,
    ),
    LiquidGlassCustomSettings() => (
      optics: GlassOptics(
        refractionHeight: settings.refractionHeight,
        refractionAmount: settings.refractionAmount,
        refractionFitsShape: settings.refractionFitsShape,
        lens: settings.lens,
        sliderPosition: slider,
        blur: settings.blur,
        reduceTransparency: transparency,
      ),
      lens: null,
      appearance: GlassAppearance(
        colorModel: glassColorModelOf(
          settings.colorModel,
          brightness: brightness,
          highContrast: highContrast,
        ),
      ),
      shadows: [for (final shadow in settings.shadows) shapeShadowOf(shadow)],
    ),
  };
}

ResolvedGlass _lens(GlassLensLaw law, Brightness brightness) => (
  optics: law.opticsAt(null),
  lens: law,
  appearance: GlassAppearance(
    colorModel: law.small
        ? Ios27LensLook.small(brightness: brightness)
        : Ios27LensLook(brightness: brightness),
  ),
  shadows: const [],
);

ResolvedGlass _loupe(GlassLoupeLaw law, Brightness brightness) => (
  optics: law.opticsAt(null),
  lens: law,
  appearance: GlassAppearance(
    colorModel: Ios27LoupeLook(brightness: brightness),
  ),
  shadows: const [],
);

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
    blursAs: Ios27RegularLook(brightness: brightness),
  ),
  LiquidGlassIos27ColorModel(clear: false) => Ios27RegularLook(
    brightness: brightness,
    highContrast: highContrast,
  ),
  LiquidGlassIos27ColorModel(clear: true) => Ios27ClearLook(
    brightness: brightness,
    highContrast: highContrast,
  ),
  LiquidGlassIos27LensColorModel(small: false) => Ios27LensLook(
    brightness: brightness,
  ),
  LiquidGlassIos27LensColorModel(small: true) => Ios27LensLook.small(
    brightness: brightness,
  ),
};
