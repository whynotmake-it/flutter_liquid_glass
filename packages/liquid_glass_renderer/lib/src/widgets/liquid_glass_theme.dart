import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_theme_data.dart';

/// The system state glass below draws under, and where it draws fake glass:
/// the appearance, Increase Contrast, the Liquid Glass slider, Reduce
/// Transparency, Reduce Motion, the system's wish for less resource use and
/// the fallback policy ([LiquidGlassThemeData]).
///
/// [data] replaces the theme above; [LiquidGlassTheme.merge] lays only the
/// values it is given over it. Where no theme gives
/// [LiquidGlassThemeData.brightness], [LiquidGlassThemeData.highContrast] or
/// [LiquidGlassThemeData.reduceMotion], glass follows the platform's
/// (`MediaQuery`). Flutter reports neither the
/// slider nor Reduce Transparency, so an app passes them once, above its
/// glass:
///
/// ```dart
/// LiquidGlassTheme.merge(
///   sliderPosition: settings.glassSlider,
///   reduceTransparency: settings.reduceTransparency,
///   child: app,
/// )
/// ```
///
/// A route or overlay that captures the themes of where it was shown
/// (`InheritedTheme.capture`) carries this one too: a theme made by [merge]
/// lays its own values again over the theme where the route shows, so the
/// route follows that theme as it changes. Of two themes made by [merge]
/// between where a route was shown and its navigator, the route carries the
/// nearer one.
class LiquidGlassTheme extends InheritedTheme {
  /// Puts [data] in place of the theme above for [child].
  const LiquidGlassTheme({
    required this.data,
    required super.child,
    super.key,
  }) : _merged = null;

  const LiquidGlassTheme._merged({
    required this.data,
    required _Merged this._merged,
    required super.child,
    super.key,
  });

  final _Merged? _merged;

  /// Lays the values given over the theme above for [child]; a value left
  /// null keeps the one above.
  ///
  /// Each is the [LiquidGlassThemeData] field of its name: [brightness] is
  /// light or dark glass, [highContrast] glass under Increase Contrast,
  /// [sliderPosition] the Liquid Glass slider from 0 (Clear) to 1 (Tinted),
  /// [reduceTransparency] and [reduceMotion] glass under those settings,
  /// [prefersReducedResourceUsage] whether the system asks for less work,
  /// which draws fake glass everywhere, and [fallback] where glass draws fake
  /// glass otherwise.
  static Widget merge({
    required Widget child,
    Brightness? brightness,
    bool? highContrast,
    double? sliderPosition,
    bool? reduceTransparency,
    bool? reduceMotion,
    bool? prefersReducedResourceUsage,
    LiquidGlassFallback? fallback,
    Key? key,
  }) => _merge(
    (above) => above.copyWith(
      brightness: brightness,
      highContrast: highContrast,
      sliderPosition: sliderPosition,
      reduceTransparency: reduceTransparency,
      reduceMotion: reduceMotion,
      prefersReducedResourceUsage: prefersReducedResourceUsage,
      fallback: fallback,
    ),
    child,
    key,
  );

  static Widget _merge(_Merged merged, Widget child, Key? key) => Builder(
    builder: (context) => LiquidGlassTheme._merged(
      key: key,
      merged: merged,
      data: merged(maybeOf(context) ?? const LiquidGlassThemeData()),
      child: child,
    ),
  );

  /// The system state for glass below.
  final LiquidGlassThemeData data;

  /// The theme at [context], with its brightness, contrast and Reduce
  /// Motion taken from `MediaQuery` where no theme gives them, so none is
  /// null.
  static LiquidGlassThemeData of(BuildContext context) {
    final data = maybeOf(context) ?? const LiquidGlassThemeData();
    return data.copyWith(
      brightness:
          data.brightness ??
          MediaQuery.maybePlatformBrightnessOf(context) ??
          Brightness.light,
      highContrast:
          data.highContrast ?? MediaQuery.maybeHighContrastOf(context) ?? false,
      reduceMotion:
          data.reduceMotion ??
          MediaQuery.maybeDisableAnimationsOf(context) ??
          false,
    );
  }

  /// The data of the nearest theme above [context] as it was given, or null
  /// without one.
  static LiquidGlassThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiquidGlassTheme>()?.data;

  @override
  Widget wrap(BuildContext context, Widget child) => switch (_merged) {
    final merged? => _merge(merged, child, null),
    null => LiquidGlassTheme(data: data, child: child),
  };

  @override
  bool updateShouldNotify(LiquidGlassTheme oldWidget) => oldWidget.data != data;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    data.debugFillProperties(properties);
  }
}

typedef _Merged = LiquidGlassThemeData Function(LiquidGlassThemeData above);
