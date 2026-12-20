// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolbar.dart';

mixin _$GlassToolbarStyle on GlassStyle<GlassToolbarStyle> {
  GlassToolbarStyle get _self => this as GlassToolbarStyle;

  @override
  GlassToolbarStyle merge(GlassToolbarStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassToolbarStyle(
      brightness: self.brightness ?? other.brightness,
      itemStyle: self.itemStyle?.merge(other.itemStyle) ?? other.itemStyle,
      metrics: self.metrics ?? other.metrics,
      glass: self.glass ?? other.glass,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassToolbarStyle copyWith({
    Brightness? brightness,
    GlassBarItemStyle? itemStyle,
    GlassBarMetrics? metrics,
    Glass? glass,
  }) {
    final self = _self;
    return GlassToolbarStyle(
      brightness: brightness ?? self.brightness,
      itemStyle: itemStyle ?? self.itemStyle,
      metrics: metrics ?? self.metrics,
      glass: glass ?? self.glass,
    );
  }

  @override
  GlassToolbarStyle lerp(GlassToolbarStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassToolbarStyle(
      brightness: t < 0.5 ? self.brightness : other.brightness,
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
    return other is GlassToolbarStyle &&
        other.brightness == self.brightness &&
        other.itemStyle == self.itemStyle &&
        other.metrics == self.metrics &&
        other.glass == self.glass;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.brightness,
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
