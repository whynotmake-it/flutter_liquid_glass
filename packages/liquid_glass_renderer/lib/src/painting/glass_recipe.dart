import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_recipe_groups.dart';

/// What one glass shape draws with, as its look sets it for the shape's
/// size (`GlassLook.recipeAt`): blur, blur fill, face, bleed, ring shadow,
/// dark edge and rim highlight.
///
/// The rest of the glass is drawn from elsewhere: its refraction from the
/// layer's settings, its drop shadow and the law of its tint from its look.
@immutable
final class GlassRecipe {
  /// A recipe of the given groups.
  const GlassRecipe({
    required this.blur,
    required this.blurFill,
    required this.face,
    required this.bleed,
    required this.ringShadow,
    required this.darkSpecular,
    required this.rimHighlight,
  });

  /// How the glass blurs what it shows, by depth.
  final BlurRecipe blur;

  /// The wide blur mixed into what the glass shows.
  final BlurFillRecipe blurFill;

  /// The colour of the glass's face.
  final FaceRecipe face;

  /// The veil of what lies outside large glass, over its face.
  final BleedRecipe bleed;

  /// The dark band inside the glass's top edge.
  final RingShadowRecipe ringShadow;

  /// The dark line just outside the glass's edge.
  final DarkSpecularRecipe darkSpecular;

  /// The lit rim of the glass.
  final RimHighlightRecipe rimHighlight;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassRecipe &&
          other.blur == blur &&
          other.blurFill == blurFill &&
          other.face == face &&
          other.bleed == bleed &&
          other.ringShadow == ringShadow &&
          other.darkSpecular == darkSpecular &&
          other.rimHighlight == rimHighlight;

  @override
  int get hashCode => Object.hash(
    blur,
    blurFill,
    face,
    bleed,
    ringShadow,
    darkSpecular,
    rimHighlight,
  );

  @override
  String toString() =>
      'GlassRecipe($blur, $blurFill, $face, $bleed, $ringShadow, '
      '$darkSpecular, $rimHighlight)';
}

/// [slider] within 0..1, snapped to the steps of 0.05 iOS's Liquid Glass
/// slider takes.
double snapSlider(double slider) =>
    (clampDouble(slider, 0, 1) * 20).roundToDouble() / 20;

/// The law a tint's ramp follows over each of the tint's channels c: where
/// the face is black a channel becomes the larger of `lowFloor` and
/// `lowScale * c + lowBias`, where it is white `highScale * c + highBias`.
/// The face's brightness runs by its luma where `lumaWeight` is 1 and by
/// each channel where it is 0.
@internal
typedef TintLaw = ({
  double lowScale,
  double lowBias,
  double lowFloor,
  double highScale,
  double highBias,
  double lumaWeight,
});
