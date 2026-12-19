import 'package:liquid_glass_renderer/src/ios27/ios27_lens.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_lens.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_settings.dart';

/// The lens glass of [settings] draws where its shorter side is [shortSide]
/// logical pixels: custom glass's own, and a lifted lens's
/// (`LiquidGlassSettings.ios27Lens`) at that size and lift, which parts
/// colors at its rim, and the loupe's (`LiquidGlassSettings.ios27Loupe`) as
/// far open; other glass has none.
///
/// Content painted over glass through `LiquidGlassBentContent.paint` parts
/// as the glass parts what lies under it with this lens as its `parting`.
LiquidGlassLens liquidGlassLensOf(
  LiquidGlassSettings settings, {
  required double shortSide,
}) => switch (settings) {
  LiquidGlassCustomSettings(:final lens) => lens,
  LiquidGlassIos27LensSettings(:final lift, :final small, :final pulls) =>
    GlassLensLaw(
      lift: lift,
      small: small,
      pulls: pulls,
      resting: const GlassOptics.ios27Regular(),
    ).opticsAt(shortSide).lens,
  LiquidGlassIos27LoupeSettings(:final open) => GlassLoupeLaw(
    open: open,
    reduceTransparency: false,
    reduceMotion: false,
  ).opticsAt(shortSide).lens,
  LiquidGlassIos27Settings() => LiquidGlassLens.none,
};
