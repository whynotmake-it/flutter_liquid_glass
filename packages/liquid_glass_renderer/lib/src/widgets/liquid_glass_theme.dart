import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_theme_data.dart';

/// The system state glass below draws under, and where it draws fake glass:
/// the appearance, Increase Contrast, the Liquid Glass slider, Reduce
/// Transparency and the fallback policy.
///
/// Each value given replaces the one of the theme above; a value left null
/// keeps it. Where no theme gives [brightness] or [highContrast], glass
/// follows the platform's (`MediaQuery`). Flutter reports neither the slider
/// nor Reduce Transparency, so an app passes them once, above its glass:
///
/// ```dart
/// LiquidGlassTheme(
///   sliderPosition: settings.glassSlider,
///   reduceTransparency: settings.reduceTransparency,
///   child: app,
/// )
/// ```
class LiquidGlassTheme extends StatelessWidget {
  /// Lays the given values over the theme above for [child].
  const LiquidGlassTheme({
    required this.child,
    this.brightness,
    this.highContrast,
    this.sliderPosition,
    this.reduceTransparency,
    this.fallback,
    super.key,
  });

  /// See [LiquidGlassThemeData.brightness].
  final Brightness? brightness;

  /// See [LiquidGlassThemeData.highContrast].
  final bool? highContrast;

  /// See [LiquidGlassThemeData.sliderPosition].
  final double? sliderPosition;

  /// See [LiquidGlassThemeData.reduceTransparency].
  final bool? reduceTransparency;

  /// See [LiquidGlassThemeData.fallback].
  final LiquidGlassFallback? fallback;

  /// The subtree the theme applies to.
  final Widget child;

  /// The theme at [context], with its brightness and contrast taken from
  /// `MediaQuery` where no theme gives them, so neither is null.
  static LiquidGlassThemeData of(BuildContext context) {
    final data = _given(context);
    return LiquidGlassThemeData(
      brightness:
          data.brightness ??
          MediaQuery.maybePlatformBrightnessOf(context) ??
          Brightness.light,
      highContrast:
          data.highContrast ?? MediaQuery.maybeHighContrastOf(context) ?? false,
      sliderPosition: data.sliderPosition,
      reduceTransparency: data.reduceTransparency,
      fallback: data.fallback,
    );
  }

  static LiquidGlassThemeData _given(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_InheritedLiquidGlassTheme>()
          ?.data ??
      const LiquidGlassThemeData();

  @override
  Widget build(BuildContext context) {
    final outer = _given(context);
    return _InheritedLiquidGlassTheme(
      data: LiquidGlassThemeData(
        brightness: brightness ?? outer.brightness,
        highContrast: highContrast ?? outer.highContrast,
        sliderPosition: sliderPosition ?? outer.sliderPosition,
        reduceTransparency: reduceTransparency ?? outer.reduceTransparency,
        fallback: fallback ?? outer.fallback,
      ),
      child: child,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty('brightness', brightness, defaultValue: null))
      ..add(
        DiagnosticsProperty('highContrast', highContrast, defaultValue: null),
      )
      ..add(
        DoubleProperty('sliderPosition', sliderPosition, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty(
          'reduceTransparency',
          reduceTransparency,
          defaultValue: null,
        ),
      )
      ..add(EnumProperty('fallback', fallback, defaultValue: null));
  }
}

class _InheritedLiquidGlassTheme extends InheritedWidget {
  const _InheritedLiquidGlassTheme({required this.data, required super.child});

  final LiquidGlassThemeData data;

  @override
  bool updateShouldNotify(_InheritedLiquidGlassTheme oldWidget) =>
      oldWidget.data != data;
}
