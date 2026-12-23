// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'refresh_control.dart';

mixin _$GlassRefreshControlStyle on GlassStyle<GlassRefreshControlStyle> {
  GlassRefreshControlStyle get _self => this as GlassRefreshControlStyle;

  @override
  GlassRefreshControlStyle merge(GlassRefreshControlStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassRefreshControlStyle(
      color: self.color ?? other.color,
      titleTextStyle:
          other.titleTextStyle?.merge(self.titleTextStyle) ??
          self.titleTextStyle,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassRefreshControlStyle copyWith({Color? color, TextStyle? titleTextStyle}) {
    final self = _self;
    return GlassRefreshControlStyle(
      color: color ?? self.color,
      titleTextStyle: titleTextStyle ?? self.titleTextStyle,
    );
  }

  @override
  GlassRefreshControlStyle lerp(GlassRefreshControlStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassRefreshControlStyle(
      color: GlassDynamicColor.lerp(self.color, other.color, t),
      titleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.titleTextStyle,
        other.titleTextStyle,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassRefreshControlStyle &&
        other.color == self.color &&
        other.titleTextStyle == self.titleTextStyle;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(self.color, self.titleTextStyle);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>('color', self.color, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'titleTextStyle',
        self.titleTextStyle,
        defaultValue: null,
      ),
    );
  }
}
