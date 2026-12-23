import 'dart:ui' show Color;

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
/// [GlassColorModel.direct] may be retuned before 1.0; a look
/// ([GlassLook]) follows its platform's glass.
@immutable
final class GlassAppearance {
  /// Creates a per-shape glass appearance of [colorModel]:
  /// [GlassColorModel.direct] adds no material of its own, a look
  /// ([GlassLook]) its platform's.
  const GlassAppearance({
    required this.colorModel,
    this.tint = const Color(0x00000000),
    this.visibility = 1,
  });

  /// Material tint; alpha controls how strongly it mixes with the backdrop.
  /// No tint by default.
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
