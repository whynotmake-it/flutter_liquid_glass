// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'segmented_control.dart';

mixin _$GlassSegmentedStyle on GlassStyle<GlassSegmentedStyle> {
  GlassSegmentedStyle get _self => this as GlassSegmentedStyle;

  @override
  GlassSegmentedStyle merge(GlassSegmentedStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassSegmentedStyle(
      backgroundColor: GlassStyle.mergeStates(
        self.backgroundColor,
        other.backgroundColor,
      ),
      thumbColor: GlassStyle.mergeStates(self.thumbColor, other.thumbColor),
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      textStyle: GlassStyle.mergeStates(
        self.textStyle,
        other.textStyle,
        merge: GlassStyle.mergeTextStyles,
      ),
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      metrics: self.metrics ?? other.metrics,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassSegmentedStyle copyWith({
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? thumbColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<TextStyle?>? textStyle,
    Color? focusColor,
    Color? hoverColor,
    GlassSegmentedMetrics? metrics,
    GlassSelectorBuilder? builder,
  }) {
    final self = _self;
    return GlassSegmentedStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      thumbColor: thumbColor ?? self.thumbColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      textStyle: textStyle ?? self.textStyle,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      metrics: metrics ?? self.metrics,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassSegmentedStyle lerp(GlassSegmentedStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassSegmentedStyle(
      backgroundColor: WidgetStateProperty.lerp<Color?>(
        self.backgroundColor,
        other.backgroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      thumbColor: WidgetStateProperty.lerp<Color?>(
        self.thumbColor,
        other.thumbColor,
        t,
        GlassDynamicColor.lerp,
      ),
      foregroundColor: WidgetStateProperty.lerp<Color?>(
        self.foregroundColor,
        other.foregroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      textStyle: WidgetStateProperty.lerp<TextStyle?>(
        self.textStyle,
        other.textStyle,
        t,
        GlassStyle.lerpNullable(TextStyle.lerp),
      ),
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
      metrics: GlassStyle.lerpNullable(GlassSegmentedMetrics.lerp)(
        self.metrics,
        other.metrics,
        t,
      ),
      builder: t < 0.5 ? self.builder : other.builder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassSegmentedStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.thumbColor == self.thumbColor &&
        other.foregroundColor == self.foregroundColor &&
        other.textStyle == self.textStyle &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.metrics == self.metrics &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.thumbColor,
      self.foregroundColor,
      self.textStyle,
      self.focusColor,
      self.hoverColor,
      self.metrics,
      self.builder,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'backgroundColor',
        self.backgroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'thumbColor',
        self.thumbColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'foregroundColor',
        self.foregroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<TextStyle?>>(
        'textStyle',
        self.textStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'focusColor',
        self.focusColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'hoverColor',
        self.hoverColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassSegmentedMetrics>(
        'metrics',
        self.metrics,
        defaultValue: null,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassSelectorBuilder>.has('builder', self.builder),
    );
  }
}
