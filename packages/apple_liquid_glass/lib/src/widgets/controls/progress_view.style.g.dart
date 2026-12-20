// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'progress_view.dart';

mixin _$GlassProgressViewStyle on GlassStyle<GlassProgressViewStyle> {
  GlassProgressViewStyle get _self => this as GlassProgressViewStyle;

  @override
  GlassProgressViewStyle merge(GlassProgressViewStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassProgressViewStyle(
      progressColor: self.progressColor ?? other.progressColor,
      trackColor: self.trackColor ?? other.trackColor,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassProgressViewStyle copyWith({
    Color? progressColor,
    Color? trackColor,
    GlassProgressViewBuilder? builder,
  }) {
    final self = _self;
    return GlassProgressViewStyle(
      progressColor: progressColor ?? self.progressColor,
      trackColor: trackColor ?? self.trackColor,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassProgressViewStyle lerp(GlassProgressViewStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassProgressViewStyle(
      progressColor: GlassDynamicColor.lerp(
        self.progressColor,
        other.progressColor,
        t,
      ),
      trackColor: GlassDynamicColor.lerp(self.trackColor, other.trackColor, t),
      builder: t < 0.5 ? self.builder : other.builder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassProgressViewStyle &&
        other.progressColor == self.progressColor &&
        other.trackColor == self.trackColor &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(self.progressColor, self.trackColor, self.builder);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>(
        'progressColor',
        self.progressColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'trackColor',
        self.trackColor,
        defaultValue: null,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassProgressViewBuilder>.has('builder', self.builder),
    );
  }
}
