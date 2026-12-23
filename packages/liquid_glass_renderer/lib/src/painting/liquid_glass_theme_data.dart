import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_support.dart';

/// Where glass draws fake glass (a blurred backdrop under a painted surface,
/// with no refraction) instead of full glass.
///
/// The limit is soft: a policy only decides where full glass could draw. Fake
/// glass always draws where full glass cannot ([LiquidGlassSupport]
/// unavailable: Skia, the web) and while it loads; there no policy draws full
/// glass.
enum LiquidGlassFallback {
  /// Fake glass also on GPUs that draw full glass slowly: OpenGL ES on
  /// Android and Apple GPUs before the A13 ([LiquidGlassDeviceClass]). The
  /// default.
  whereWeak,

  /// Full glass wherever it draws, slow GPUs included: an app that wants the
  /// whole effect on every device that can show it.
  whereUnavailable,

  /// Fake glass everywhere: an app's choice for cost, such as low power.
  always;

  /// Whether glass under this policy draws full glass on a device whose
  /// support is [support].
  bool drawsFullGlass(LiquidGlassSupport support) => switch (support) {
    LiquidGlassAvailableSupport(:final deviceClass) => switch (this) {
      LiquidGlassFallback.whereWeak =>
        deviceClass == LiquidGlassDeviceClass.capable,
      LiquidGlassFallback.whereUnavailable => true,
      LiquidGlassFallback.always => false,
    },
    LiquidGlassPendingSupport() || LiquidGlassUnavailableSupport() => false,
  };
}

/// What the system asks of glass, and where it draws fake glass: the one
/// owner of the appearance, Increase Contrast, the Liquid Glass slider,
/// Reduce Transparency, Reduce Motion, the system's wish for less resource
/// use and the fallback policy. Glass values carry none of
/// these, so every shape of a layer draws under one system state.
///
/// `LiquidGlassTheme` puts it in the tree; `LiquidGlassTheme.of` resolves it.
@immutable
final class LiquidGlassThemeData with Diagnosticable {
  /// System state for glass. A null [brightness], [highContrast] or
  /// [reduceMotion] follows `MediaQuery` where the theme is read.
  const LiquidGlassThemeData({
    this.brightness,
    this.highContrast,
    this.sliderPosition = 0,
    this.reduceTransparency = false,
    this.reduceMotion,
    this.prefersReducedResourceUsage = false,
    this.fallback = LiquidGlassFallback.whereWeak,
  });

  /// The state [t] of the way from [a] to [b]: the slider position moves
  /// linearly; the brightness, contrast, Reduce Transparency, Reduce Motion,
  /// the wish for less resource use and fallback switch halfway, as the
  /// system switches them.
  static LiquidGlassThemeData lerp(
    LiquidGlassThemeData a,
    LiquidGlassThemeData b,
    double t,
  ) {
    if (identical(a, b)) return a;
    return (t < 0.5 ? a : b).copyWith(
      sliderPosition: lerpDouble(a.sliderPosition, b.sliderPosition, t),
    );
  }

  /// Light or dark glass, or null for the platform's
  /// (`MediaQuery.platformBrightnessOf`).
  final Brightness? brightness;

  /// Whether glass draws the face iOS 27 gives it under Increase Contrast,
  /// or null for the platform's (`MediaQuery.highContrastOf`).
  final bool? highContrast;

  /// Position of the iOS 27 Liquid Glass slider in Settings, from `0`
  /// (Clear) to `1` (Tinted), drawn at the 0.05 steps the slider takes: a
  /// value between steps draws as the nearest step, one outside the range as
  /// the nearest end.
  ///
  /// Flutter does not report it, so apps pass it. The slider makes regular
  /// glass's neutral wash more opaque, and a blur left to the glass follows
  /// it, on custom direct glass too. No edge follows it, nor clear glass's
  /// face or the direct model's.
  final double sliderPosition;

  /// Whether glass draws as iOS 27 draws it under Reduce Transparency: it
  /// refracts nothing, a blur left to the glass blurs what it shows widely
  /// (35 to 50 points deep inside it, 5 at its edge) from a coarse copy, and
  /// the iOS 27 faces lie nearly flat, with no ring shadow or veil; the rim
  /// highlight, dark edge and shadows stay.
  ///
  /// Flutter does not report it, so apps pass it.
  final bool reduceTransparency;

  /// Whether glass draws as iOS 27 draws it under Reduce Motion: the text
  /// loupe (`LiquidGlassSettings.ios27Loupe`) bends nothing and parts no
  /// colours; other glass draws as it does without it. Null follows the
  /// platform's (`MediaQuery.disableAnimationsOf`, which iOS sets from
  /// Reduce Motion).
  final bool? reduceMotion;

  /// Whether the system prefers that the app scale back resource-intensive
  /// work, such as live effects: glass draws fake glass everywhere while it
  /// is on, whatever [fallback] says ([effectiveFallback]).
  ///
  /// UIKit: `UITraitCollection.systemPrefersReducedResourceUsage` (iOS 27).
  /// Flutter does not report it, so apps pass it.
  final bool prefersReducedResourceUsage;

  /// Where glass draws fake glass, as the app chose it.
  final LiquidGlassFallback fallback;

  /// Where glass draws fake glass now: everywhere while the system prefers
  /// reduced resource usage, else [fallback].
  LiquidGlassFallback get effectiveFallback =>
      prefersReducedResourceUsage ? LiquidGlassFallback.always : fallback;

  /// A copy with the given values replaced.
  LiquidGlassThemeData copyWith({
    Brightness? brightness,
    bool? highContrast,
    double? sliderPosition,
    bool? reduceTransparency,
    bool? reduceMotion,
    bool? prefersReducedResourceUsage,
    LiquidGlassFallback? fallback,
  }) => LiquidGlassThemeData(
    brightness: brightness ?? this.brightness,
    highContrast: highContrast ?? this.highContrast,
    sliderPosition: sliderPosition ?? this.sliderPosition,
    reduceTransparency: reduceTransparency ?? this.reduceTransparency,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    prefersReducedResourceUsage:
        prefersReducedResourceUsage ?? this.prefersReducedResourceUsage,
    fallback: fallback ?? this.fallback,
  );

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassThemeData &&
      other.brightness == brightness &&
      other.highContrast == highContrast &&
      other.sliderPosition == sliderPosition &&
      other.reduceTransparency == reduceTransparency &&
      other.reduceMotion == reduceMotion &&
      other.prefersReducedResourceUsage == prefersReducedResourceUsage &&
      other.fallback == fallback;

  @override
  int get hashCode => Object.hash(
    brightness,
    highContrast,
    sliderPosition,
    reduceTransparency,
    reduceMotion,
    prefersReducedResourceUsage,
    fallback,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty('brightness', brightness, defaultValue: null))
      ..add(
        DiagnosticsProperty('highContrast', highContrast, defaultValue: null),
      )
      ..add(DoubleProperty('sliderPosition', sliderPosition, defaultValue: 0))
      ..add(
        FlagProperty(
          'reduceTransparency',
          value: reduceTransparency,
          ifTrue: 'reduce transparency',
        ),
      )
      ..add(
        DiagnosticsProperty('reduceMotion', reduceMotion, defaultValue: null),
      )
      ..add(
        FlagProperty(
          'prefersReducedResourceUsage',
          value: prefersReducedResourceUsage,
          ifTrue: 'prefers reduced resource usage',
        ),
      )
      ..add(
        EnumProperty(
          'fallback',
          fallback,
          defaultValue: LiquidGlassFallback.whereWeak,
        ),
      );
  }
}
