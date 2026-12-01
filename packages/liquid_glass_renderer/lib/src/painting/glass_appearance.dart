import 'dart:ui' show Brightness, Color;

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_color_model.dart';

/// Lightweight color and materialization controls for one glass shape.
///
/// The lens and the blur belong to the settings of the containing
/// `LiquidGlassLayer`, the lit rim to [colorModel]. These values may differ
/// between shapes that share a layer, but for how they blur and fill: real
/// glass does both for all of a layer's shapes as its first shape's
/// [colorModel] does (see `GlassOptics`).
///
/// Colors and color transfers are display-referred. The defaults of
/// [GlassColorModel.direct] may be retuned before 1.0; the
/// version-named presets (`ios27*`) track Apple's appearance on that OS
/// version.
@immutable
final class GlassAppearance {
  /// Creates a per-shape glass appearance of [colorModel]:
  /// [GlassColorModel.direct] adds no material of its own;
  /// [GlassAppearance.ios27Regular] and
  /// [GlassAppearance.ios27Clear] are the iOS 27 ones.
  const GlassAppearance({
    required this.colorModel,
    this.tint = const Color(0x00000000),
    this.visibility = 1,
  });

  /// The iOS 27 regular material (`Glass.regular`, which Apple also uses
  /// for toolbars and `.glass` buttons) in [brightness], with the face of
  /// the Increase Contrast setting where [highContrast] says so. Its
  /// face follows the size of the shape that wears it (see
  /// [GlassColorModel.ios27Regular]).
  const GlassAppearance.ios27Regular({
    required Brightness brightness,
    bool highContrast = false,
    this.tint = const Color(0x00000000),
    this.visibility = 1,
  }) : colorModel = brightness == Brightness.dark
           ? (highContrast ? _darkContrast : _dark)
           : (highContrast ? _lightContrast : _light);

  /// The iOS 27 `Glass.clear` appearance in [brightness]
  /// ([GlassColorModel.ios27Clear]), with the face of the Increase
  /// Contrast setting where [highContrast] says so.
  const GlassAppearance.ios27Clear({
    required Brightness brightness,
    bool highContrast = false,
    this.tint = const Color(0x00000000),
    this.visibility = 1,
  }) : colorModel = brightness == Brightness.dark
           ? (highContrast ? _clearDarkContrast : _clearDark)
           : (highContrast ? _clearLightContrast : _clearLight);

  static const _light = GlassColorModel.ios27Regular(
    brightness: Brightness.light,
  );
  static const _dark = GlassColorModel.ios27Regular(
    brightness: Brightness.dark,
  );
  static const _lightContrast = GlassColorModel.ios27Regular(
    brightness: Brightness.light,
    highContrast: true,
  );
  static const _darkContrast = GlassColorModel.ios27Regular(
    brightness: Brightness.dark,
    highContrast: true,
  );
  static const _clearLight = GlassColorModel.ios27Clear(
    brightness: Brightness.light,
  );
  static const _clearDark = GlassColorModel.ios27Clear(
    brightness: Brightness.dark,
  );
  static const _clearLightContrast = GlassColorModel.ios27Clear(
    brightness: Brightness.light,
    highContrast: true,
  );
  static const _clearDarkContrast = GlassColorModel.ios27Clear(
    brightness: Brightness.dark,
    highContrast: true,
  );

  /// Material tint; alpha controls how strongly it mixes with the backdrop.
  /// Every constructor defaults to no tint.
  final Color tint;

  /// Shape materialization progress from zero to one. Glass draws a value
  /// past either end, such as a spring's overshoot, as that end.
  ///
  /// This is one shape's own visibility; a `LiquidGlassVisibility` above the
  /// shape fades every shape below it, and the shape shows the product of
  /// the two.
  final double visibility;

  /// The transfer model used to combine [tint] with the backdrop.
  ///
  /// [GlassColorModel.direct] carries its own saturation, gamma and
  /// vibrancy; the iOS 27 models take theirs from their recipe, worn at the
  /// size of the shape that wears the appearance.
  final GlassColorModel colorModel;

  /// Returns a copy with the supplied appearance controls replaced.
  GlassAppearance copyWith({
    Color? tint,
    double? visibility,
    GlassColorModel? colorModel,
  }) => GlassAppearance(
    tint: tint ?? this.tint,
    visibility: visibility ?? this.visibility,
    colorModel: colorModel ?? this.colorModel,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlassAppearance &&
          other.tint == tint &&
          other.visibility == visibility &&
          other.colorModel == colorModel;

  @override
  int get hashCode => Object.hash(tint, visibility, colorModel);

  @override
  String toString() =>
      'GlassAppearance(tint: $tint, visibility: $visibility, '
      'colorModel: $colorModel)';
}

/// [visibility] as glass draws it: within zero to one.
@internal
double drawnVisibility(double visibility) => clampDouble(visibility, 0, 1);
