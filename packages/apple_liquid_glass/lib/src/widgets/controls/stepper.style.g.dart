// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stepper.dart';

mixin _$GlassStepperStyle on GlassStyle<GlassStepperStyle> {
  GlassStepperStyle get _self => this as GlassStepperStyle;

  @override
  GlassStepperStyle merge(GlassStepperStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassStepperStyle(
      backgroundColor: GlassStyle.mergeStates(
        self.backgroundColor,
        other.backgroundColor,
      ),
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      dividerColor: self.dividerColor ?? other.dividerColor,
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      metrics: self.metrics ?? other.metrics,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassStepperStyle copyWith({
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? foregroundColor,
    Color? dividerColor,
    Color? focusColor,
    Color? hoverColor,
    GlassStepperMetrics? metrics,
    GlassStepperBuilder? builder,
  }) {
    final self = _self;
    return GlassStepperStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      dividerColor: dividerColor ?? self.dividerColor,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      metrics: metrics ?? self.metrics,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassStepperStyle lerp(GlassStepperStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassStepperStyle(
      backgroundColor: WidgetStateProperty.lerp<Color?>(
        self.backgroundColor,
        other.backgroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      foregroundColor: WidgetStateProperty.lerp<Color?>(
        self.foregroundColor,
        other.foregroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      dividerColor: GlassDynamicColor.lerp(
        self.dividerColor,
        other.dividerColor,
        t,
      ),
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
      metrics: GlassStyle.lerpNullable(GlassStepperMetrics.lerp)(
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
    return other is GlassStepperStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.foregroundColor == self.foregroundColor &&
        other.dividerColor == self.dividerColor &&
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
      self.foregroundColor,
      self.dividerColor,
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
        'foregroundColor',
        self.foregroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'dividerColor',
        self.dividerColor,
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
      DiagnosticsProperty<GlassStepperMetrics>(
        'metrics',
        self.metrics,
        defaultValue: null,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassStepperBuilder>.has('builder', self.builder),
    );
  }
}
