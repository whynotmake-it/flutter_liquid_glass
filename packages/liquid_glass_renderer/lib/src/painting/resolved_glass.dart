import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_color_model.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_settings.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_theme_data.dart';

/// What a layer of some settings draws under a theme: the one place an iOS
/// kind meets the system state, for real and fake glass alike.
///
/// `optics` are the layer's; a lifted lens's change with its short side,
/// which its `lens` law gives once the layer knows it. `appearance` is the
/// face every shape wears with its own tint, and `shadows` the shadows every
/// shape casts.
@internal
typedef ResolvedGlass = ({
  GlassOptics optics,
  GlassLensLaw? lens,
  GlassAppearance appearance,
  List<ShapeShadow> shadows,
});

/// [settings] under [theme].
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
        colorModel: GlassColorModel.ios27Regular(
          brightness: brightness,
          highContrast: highContrast,
        ),
      ),
      shadows: castsShadow
          ? [ShapeShadow.ios27Regular(brightness: brightness)]
          : const [],
    ),
    LiquidGlassIos27Settings(clear: true) => (
      optics: GlassOptics.ios27Clear(
        sliderPosition: slider,
        reduceTransparency: transparency,
      ),
      lens: null,
      appearance: GlassAppearance(
        colorModel: GlassColorModel.ios27Clear(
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
        ? GlassColorModel.ios27SmallLens(brightness: brightness)
        : GlassColorModel.ios27Lens(brightness: brightness),
  ),
  shadows: const [],
);

/// The optics of a lens iOS lifts out of a held control, [lift] of the way
/// lifted, over [resting], the optics of the glass it rests as, as on iOS 27.2.
///
/// At rest a small lens (a knob or a thumb) bends what lies under it by 50
/// and blurs it by 6, and a large lens rests clear. Lifted, a lens's edge
/// bends by a share of its short side over a bevel of another share, a
/// lens that [pulls] reads its surroundings in by up to 9 points over 36, and
/// a large lens parts colours at its rim ([lensParting]). A lens of no known
/// short side keeps the bevel of the glass it rests as.
@internal
@immutable
final class GlassLensLaw {
  /// The law of a lens [lift] of the way lifted over [resting].
  const GlassLensLaw({
    required this.lift,
    required this.small,
    required this.pulls,
    required this.resting,
  });

  /// How far the lens is lifted, from 0 at rest to 1.
  final double lift;

  /// Whether the lens is a knob's or a thumb's.
  final bool small;

  /// Whether the lens pulls in its surroundings as it lifts.
  final bool pulls;

  /// The optics of the glass the lens rests as.
  final GlassOptics resting;

  /// How far a lifted lens reads its surroundings in at its edge, and how
  /// deep from the edge the pull reaches, in logical pixels.
  static const lensPull = (amount: 9.0, depth: 36.0);

  /// The optics at [shortSide], the lens's short side as the glass draws it,
  /// or with none known yet.
  GlassOptics opticsAt(double? shortSide) {
    final l = lift.clamp(0.0, 1.0);
    final base = resting.copyWith(
      blur: small ? 6 * (1 - l) : 0,
      lens: resting.lens.copyWith(
        pull: pulls ? lensPull.amount * l : 0,
        pullDepth: pulls ? lensPull.depth : 0,
        dispersion: 0,
      ),
    );
    if (shortSide == null) {
      return small ? base.copyWith(refractionAmount: 50 * (1 - l)) : base;
    }
    final lifted = (small ? 0.3 : 0.15) * shortSide;
    final bevel = (small ? 0.18 : 0.1) * shortSide;
    final parting = small ? null : lensParting(shortSide, lift: l);
    return base.copyWith(
      refractionAmount: small ? 50 + (lifted - 50) * l : lifted * l,
      refractionHeight: small
          ? resting.refractionHeight + (bevel - resting.refractionHeight) * l
          : bevel,
      lens: base.lens.copyWith(
        aberration: parting?.amount ?? 0,
        aberrationDepth: lensParting(shortSide).depth,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassLensLaw &&
      other.lift == lift &&
      other.small == small &&
      other.pulls == pulls &&
      other.resting == resting;

  @override
  int get hashCode => Object.hash(lift, small, pulls, resting);
}

/// How far a lifted lens of short side [shortSide], lifted by [lift], parts
/// colours at its rim, in logical pixels (1/19 of the short side), and how
/// deep from the rim the parting fades to nothing (0.2 of it): the glass's
/// own and the content drawn over it alike.
@internal
({double amount, double depth}) lensParting(
  double shortSide, {
  double lift = 1,
}) => (amount: shortSide / 19 * lift, depth: 0.2 * shortSide);
