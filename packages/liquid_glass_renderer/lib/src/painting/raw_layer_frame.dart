import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_field.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';

/// One frame of a live `RawGlassLayer`: what it shades with.
@immutable
final class RawLayerFrame {
  /// Describes one frame of a layer.
  const RawLayerFrame({
    required this.settings,
    this.field,
    this.defaultAppearance,
    this.shadows,
    this.lens,
    this.blur = 0,
  });

  /// What the layer's glass draws with (`RawGlassLayer.settings`).
  final GlassOptics settings;

  /// See `RawGlassLayer.field`.
  final LiquidGlassField? field;

  /// See `RawGlassLayer.defaultAppearance`.
  final GlassAppearance? defaultAppearance;

  /// See `RawGlassLayer.shadows`; null for none.
  final List<ShapeShadow>? shadows;

  /// The law a lifted lens's optics follow at its short side, which then
  /// stand in for [settings]; null for optics that are [settings].
  final GlassOpticsLaw? lens;

  /// See `LiquidGlassLayerFrame.contentBlurSigma`.
  final double blur;

  @override
  bool operator ==(Object other) =>
      other is RawLayerFrame &&
      other.settings == settings &&
      other.field == field &&
      other.defaultAppearance == defaultAppearance &&
      listEquals(other.shadows, shadows) &&
      other.lens == lens &&
      other.blur == blur;

  @override
  int get hashCode => Object.hash(
    settings,
    field,
    defaultAppearance,
    Object.hashAll(shadows ?? const []),
    lens,
    blur,
  );

  @override
  String toString() =>
      'RawLayerFrame($settings'
      '${field == null ? '' : ', field: $field'}'
      '${defaultAppearance == null ? '' : ', '
                'defaultAppearance: $defaultAppearance'}'
      '${shadows == null ? '' : ', shadows: $shadows'}'
      '${blur == 0 ? '' : ', blur: $blur'})';
}
