// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'navigation_bar_style.dart';

mixin _$GlassNavigationBarStyle on GlassStyle<GlassNavigationBarStyle> {
  GlassNavigationBarStyle get _self => this as GlassNavigationBarStyle;

  @override
  GlassNavigationBarStyle merge(GlassNavigationBarStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassNavigationBarStyle(
      brightness: self.brightness ?? other.brightness,
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      foregroundColor: self.foregroundColor ?? other.foregroundColor,
      titleTextStyle:
          other.titleTextStyle?.merge(self.titleTextStyle) ??
          self.titleTextStyle,
      largeTitleTextStyle:
          other.largeTitleTextStyle?.merge(self.largeTitleTextStyle) ??
          self.largeTitleTextStyle,
      itemStyle: self.itemStyle?.merge(other.itemStyle) ?? other.itemStyle,
      metrics: self.metrics ?? other.metrics,
      glass: self.glass ?? other.glass,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassNavigationBarStyle copyWith({
    Brightness? brightness,
    Color? backgroundColor,
    Color? foregroundColor,
    TextStyle? titleTextStyle,
    TextStyle? largeTitleTextStyle,
    GlassBarItemStyle? itemStyle,
    GlassBarMetrics? metrics,
    Glass? glass,
  }) {
    final self = _self;
    return GlassNavigationBarStyle(
      brightness: brightness ?? self.brightness,
      backgroundColor: backgroundColor ?? self.backgroundColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      titleTextStyle: titleTextStyle ?? self.titleTextStyle,
      largeTitleTextStyle: largeTitleTextStyle ?? self.largeTitleTextStyle,
      itemStyle: itemStyle ?? self.itemStyle,
      metrics: metrics ?? self.metrics,
      glass: glass ?? self.glass,
    );
  }

  @override
  GlassNavigationBarStyle lerp(GlassNavigationBarStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassNavigationBarStyle(
      brightness: t < 0.5 ? self.brightness : other.brightness,
      backgroundColor: GlassDynamicColor.lerp(
        self.backgroundColor,
        other.backgroundColor,
        t,
      ),
      foregroundColor: GlassDynamicColor.lerp(
        self.foregroundColor,
        other.foregroundColor,
        t,
      ),
      titleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.titleTextStyle,
        other.titleTextStyle,
        t,
      ),
      largeTitleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.largeTitleTextStyle,
        other.largeTitleTextStyle,
        t,
      ),
      itemStyle: GlassBarItemStyle.lerp(self.itemStyle, other.itemStyle, t),
      metrics: GlassStyle.lerpNullable(GlassBarMetrics.lerp)(
        self.metrics,
        other.metrics,
        t,
      ),
      glass: GlassStyle.lerpNullable(Glass.lerp)(self.glass, other.glass, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassNavigationBarStyle &&
        other.brightness == self.brightness &&
        other.backgroundColor == self.backgroundColor &&
        other.foregroundColor == self.foregroundColor &&
        other.titleTextStyle == self.titleTextStyle &&
        other.largeTitleTextStyle == self.largeTitleTextStyle &&
        other.itemStyle == self.itemStyle &&
        other.metrics == self.metrics &&
        other.glass == self.glass;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.brightness,
      self.backgroundColor,
      self.foregroundColor,
      self.titleTextStyle,
      self.largeTitleTextStyle,
      self.itemStyle,
      self.metrics,
      self.glass,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Brightness>(
        'brightness',
        self.brightness,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'backgroundColor',
        self.backgroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'foregroundColor',
        self.foregroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'titleTextStyle',
        self.titleTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'largeTitleTextStyle',
        self.largeTitleTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassBarItemStyle>(
        'itemStyle',
        self.itemStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassBarMetrics>(
        'metrics',
        self.metrics,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Glass>('glass', self.glass, defaultValue: null),
    );
  }
}
