// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_indicator.dart';

mixin _$GlassActivityIndicatorStyle on GlassStyle<GlassActivityIndicatorStyle> {
  GlassActivityIndicatorStyle get _self => this as GlassActivityIndicatorStyle;

  @override
  GlassActivityIndicatorStyle merge(GlassActivityIndicatorStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassActivityIndicatorStyle(
      color: self.color ?? other.color,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassActivityIndicatorStyle copyWith({
    Color? color,
    GlassActivityIndicatorBuilder? builder,
  }) {
    final self = _self;
    return GlassActivityIndicatorStyle(
      color: color ?? self.color,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassActivityIndicatorStyle lerp(
    GlassActivityIndicatorStyle? other,
    double t,
  ) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassActivityIndicatorStyle(
      color: GlassDynamicColor.lerp(self.color, other.color, t),
      builder: t < 0.5 ? self.builder : other.builder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassActivityIndicatorStyle &&
        other.color == self.color &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(self.color, self.builder);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>('color', self.color, defaultValue: null),
    );
    properties.add(
      ObjectFlagProperty<GlassActivityIndicatorBuilder>.has(
        'builder',
        self.builder,
      ),
    );
  }
}
