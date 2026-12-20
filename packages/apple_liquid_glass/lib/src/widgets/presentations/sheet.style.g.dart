// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sheet.dart';

mixin _$GlassSheetStyle on GlassStyle<GlassSheetStyle> {
  GlassSheetStyle get _self => this as GlassSheetStyle;

  @override
  GlassSheetStyle merge(GlassSheetStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassSheetStyle(
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      dragHandleColor: self.dragHandleColor ?? other.dragHandleColor,
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
      cornerRadius: self.cornerRadius ?? other.cornerRadius,
      formSize: self.formSize ?? other.formSize,
      backgroundBuilder: self.backgroundBuilder ?? other.backgroundBuilder,
      dragHandleBuilder: self.dragHandleBuilder ?? other.dragHandleBuilder,
      motion: self.motion?.merge(other.motion) ?? other.motion,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassSheetStyle copyWith({
    Color? backgroundColor,
    Color? dragHandleColor,
    TextStyle? textStyle,
    double? cornerRadius,
    Size? formSize,
    GlassSheetBackgroundBuilder? backgroundBuilder,
    GlassSheetDragHandleBuilder? dragHandleBuilder,
    GlassSheetMotionStyle? motion,
  }) {
    final self = _self;
    return GlassSheetStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      dragHandleColor: dragHandleColor ?? self.dragHandleColor,
      textStyle: textStyle ?? self.textStyle,
      cornerRadius: cornerRadius ?? self.cornerRadius,
      formSize: formSize ?? self.formSize,
      backgroundBuilder: backgroundBuilder ?? self.backgroundBuilder,
      dragHandleBuilder: dragHandleBuilder ?? self.dragHandleBuilder,
      motion: motion ?? self.motion,
    );
  }

  @override
  GlassSheetStyle lerp(GlassSheetStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassSheetStyle(
      backgroundColor: GlassDynamicColor.lerp(
        self.backgroundColor,
        other.backgroundColor,
        t,
      ),
      dragHandleColor: GlassDynamicColor.lerp(
        self.dragHandleColor,
        other.dragHandleColor,
        t,
      ),
      textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.textStyle,
        other.textStyle,
        t,
      ),
      cornerRadius: GlassStyle.lerpNullable(lerpDouble)(
        self.cornerRadius,
        other.cornerRadius,
        t,
      ),
      formSize: GlassStyle.lerpNullable(Size.lerp)(
        self.formSize,
        other.formSize,
        t,
      ),
      backgroundBuilder: t < 0.5
          ? self.backgroundBuilder
          : other.backgroundBuilder,
      dragHandleBuilder: t < 0.5
          ? self.dragHandleBuilder
          : other.dragHandleBuilder,
      motion: GlassSheetMotionStyle.lerp(self.motion, other.motion, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassSheetStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.dragHandleColor == self.dragHandleColor &&
        other.textStyle == self.textStyle &&
        other.cornerRadius == self.cornerRadius &&
        other.formSize == self.formSize &&
        other.backgroundBuilder == self.backgroundBuilder &&
        other.dragHandleBuilder == self.dragHandleBuilder &&
        other.motion == self.motion;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.dragHandleColor,
      self.textStyle,
      self.cornerRadius,
      self.formSize,
      self.backgroundBuilder,
      self.dragHandleBuilder,
      self.motion,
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
        'dragHandleColor',
        self.dragHandleColor,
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
      DoubleProperty('cornerRadius', self.cornerRadius, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<Size>('formSize', self.formSize, defaultValue: null),
    );
    properties.add(
      ObjectFlagProperty<GlassSheetBackgroundBuilder>.has(
        'backgroundBuilder',
        self.backgroundBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassSheetDragHandleBuilder>.has(
        'dragHandleBuilder',
        self.dragHandleBuilder,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassSheetMotionStyle>(
        'motion',
        self.motion,
        defaultValue: null,
      ),
    );
  }
}

mixin _$GlassSheetMotionStyle on Diagnosticable {
  GlassSheetMotionStyle get _self => this as GlassSheetMotionStyle;

  /// This style over [other]: a field this style leaves null comes from
  /// [other].
  GlassSheetMotionStyle merge(GlassSheetMotionStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassSheetMotionStyle(
      spring: self.spring ?? other.spring,
      flingSpring: self.flingSpring ?? other.flingSpring,
      release: self.release ?? other.release,
      flingVelocity: self.flingVelocity ?? other.flingVelocity,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassSheetMotionStyle copyWith({
    Spring? spring,
    Spring? flingSpring,
    Projection? release,
    double? flingVelocity,
  }) {
    final self = _self;
    return GlassSheetMotionStyle(
      spring: spring ?? self.spring,
      flingSpring: flingSpring ?? self.flingSpring,
      release: release ?? self.release,
      flingVelocity: flingVelocity ?? self.flingVelocity,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassSheetMotionStyle &&
        other.spring == self.spring &&
        other.flingSpring == self.flingSpring &&
        other.release == self.release &&
        other.flingVelocity == self.flingVelocity;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.spring,
      self.flingSpring,
      self.release,
      self.flingVelocity,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Spring>('spring', self.spring, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<Spring>(
        'flingSpring',
        self.flingSpring,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Projection>(
        'release',
        self.release,
        defaultValue: null,
      ),
    );
    properties.add(
      DoubleProperty('flingVelocity', self.flingVelocity, defaultValue: null),
    );
  }
}

GlassSheetMotionStyle? _$lerpGlassSheetMotionStyle(
  GlassSheetMotionStyle? a,
  GlassSheetMotionStyle? b,
  double t,
) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return GlassSheetMotionStyle(
    spring: GlassStyle.lerpNullable(Spring.lerp)(a.spring, b.spring, t),
    flingSpring: GlassStyle.lerpNullable(Spring.lerp)(
      a.flingSpring,
      b.flingSpring,
      t,
    ),
    release: t < 0.5 ? a.release : b.release,
    flingVelocity: GlassStyle.lerpNullable(lerpDouble)(
      a.flingVelocity,
      b.flingVelocity,
      t,
    ),
  );
}
