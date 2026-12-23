// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toast.dart';

mixin _$GlassToastStyle on GlassStyle<GlassToastStyle> {
  GlassToastStyle get _self => this as GlassToastStyle;

  @override
  GlassToastStyle merge(GlassToastStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassToastStyle(
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      foregroundColor: self.foregroundColor ?? other.foregroundColor,
      subtitleColor: self.subtitleColor ?? other.subtitleColor,
      titleTextStyle:
          other.titleTextStyle?.merge(self.titleTextStyle) ??
          self.titleTextStyle,
      subtitleTextStyle:
          other.subtitleTextStyle?.merge(self.subtitleTextStyle) ??
          self.subtitleTextStyle,
      metrics: self.metrics ?? other.metrics,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassToastStyle copyWith({
    Color? backgroundColor,
    Color? foregroundColor,
    Color? subtitleColor,
    TextStyle? titleTextStyle,
    TextStyle? subtitleTextStyle,
    GlassToastMetrics? metrics,
  }) {
    final self = _self;
    return GlassToastStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      subtitleColor: subtitleColor ?? self.subtitleColor,
      titleTextStyle: titleTextStyle ?? self.titleTextStyle,
      subtitleTextStyle: subtitleTextStyle ?? self.subtitleTextStyle,
      metrics: metrics ?? self.metrics,
    );
  }

  @override
  GlassToastStyle lerp(GlassToastStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassToastStyle(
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
      subtitleColor: GlassDynamicColor.lerp(
        self.subtitleColor,
        other.subtitleColor,
        t,
      ),
      titleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.titleTextStyle,
        other.titleTextStyle,
        t,
      ),
      subtitleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.subtitleTextStyle,
        other.subtitleTextStyle,
        t,
      ),
      metrics: GlassStyle.lerpNullable(GlassToastMetrics.lerp)(
        self.metrics,
        other.metrics,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassToastStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.foregroundColor == self.foregroundColor &&
        other.subtitleColor == self.subtitleColor &&
        other.titleTextStyle == self.titleTextStyle &&
        other.subtitleTextStyle == self.subtitleTextStyle &&
        other.metrics == self.metrics;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.foregroundColor,
      self.subtitleColor,
      self.titleTextStyle,
      self.subtitleTextStyle,
      self.metrics,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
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
      DiagnosticsProperty<Color>(
        'subtitleColor',
        self.subtitleColor,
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
        'subtitleTextStyle',
        self.subtitleTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassToastMetrics>(
        'metrics',
        self.metrics,
        defaultValue: null,
      ),
    );
  }
}
