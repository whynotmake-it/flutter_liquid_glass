// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'badge.dart';

mixin _$GlassBadgeStyle on GlassStyle<GlassBadgeStyle> {
  GlassBadgeStyle get _self => this as GlassBadgeStyle;

  @override
  GlassBadgeStyle merge(GlassBadgeStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassBadgeStyle(
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      foregroundColor: self.foregroundColor ?? other.foregroundColor,
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
      indicatorSize: self.indicatorSize ?? other.indicatorSize,
      indicatorOnly: self.indicatorOnly ?? other.indicatorOnly,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassBadgeStyle copyWith({
    Color? backgroundColor,
    Color? foregroundColor,
    TextStyle? textStyle,
    double? indicatorSize,
    bool? indicatorOnly,
  }) {
    final self = _self;
    return GlassBadgeStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      textStyle: textStyle ?? self.textStyle,
      indicatorSize: indicatorSize ?? self.indicatorSize,
      indicatorOnly: indicatorOnly ?? self.indicatorOnly,
    );
  }

  @override
  GlassBadgeStyle lerp(GlassBadgeStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassBadgeStyle(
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
      textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.textStyle,
        other.textStyle,
        t,
      ),
      indicatorSize: GlassStyle.lerpNullable(lerpDouble)(
        self.indicatorSize,
        other.indicatorSize,
        t,
      ),
      indicatorOnly: t < 0.5 ? self.indicatorOnly : other.indicatorOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassBadgeStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.foregroundColor == self.foregroundColor &&
        other.textStyle == self.textStyle &&
        other.indicatorSize == self.indicatorSize &&
        other.indicatorOnly == self.indicatorOnly;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.foregroundColor,
      self.textStyle,
      self.indicatorSize,
      self.indicatorOnly,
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
      DiagnosticsProperty<TextStyle>(
        'textStyle',
        self.textStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DoubleProperty('indicatorSize', self.indicatorSize, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<bool>(
        'indicatorOnly',
        self.indicatorOnly,
        defaultValue: null,
      ),
    );
  }
}
