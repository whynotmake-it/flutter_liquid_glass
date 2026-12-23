// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menu_style.dart';

mixin _$GlassMenuStyle on GlassStyle<GlassMenuStyle> {
  GlassMenuStyle get _self => this as GlassMenuStyle;

  @override
  GlassMenuStyle merge(GlassMenuStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassMenuStyle(
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
      destructiveColor: self.destructiveColor ?? other.destructiveColor,
      highlightColor: self.highlightColor ?? other.highlightColor,
      secondaryColor: self.secondaryColor ?? other.secondaryColor,
      disabledColor: self.disabledColor ?? other.disabledColor,
      separatorColor: self.separatorColor ?? other.separatorColor,
      paletteSelectionColor:
          self.paletteSelectionColor ?? other.paletteSelectionColor,
      metrics: self.metrics ?? other.metrics,
      rowBuilder: self.rowBuilder ?? other.rowBuilder,
      headerBuilder: self.headerBuilder ?? other.headerBuilder,
      highlightBuilder: self.highlightBuilder ?? other.highlightBuilder,
      motion: self.motion?.merge(other.motion) ?? other.motion,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassMenuStyle copyWith({
    TextStyle? textStyle,
    Color? destructiveColor,
    Color? highlightColor,
    Color? secondaryColor,
    Color? disabledColor,
    Color? separatorColor,
    Color? paletteSelectionColor,
    GlassMenuMetrics? metrics,
    GlassMenuRowBuilder? rowBuilder,
    GlassMenuHeaderBuilder? headerBuilder,
    GlassMenuHighlightBuilder? highlightBuilder,
    GlassMenuMotionStyle? motion,
  }) {
    final self = _self;
    return GlassMenuStyle(
      textStyle: textStyle ?? self.textStyle,
      destructiveColor: destructiveColor ?? self.destructiveColor,
      highlightColor: highlightColor ?? self.highlightColor,
      secondaryColor: secondaryColor ?? self.secondaryColor,
      disabledColor: disabledColor ?? self.disabledColor,
      separatorColor: separatorColor ?? self.separatorColor,
      paletteSelectionColor:
          paletteSelectionColor ?? self.paletteSelectionColor,
      metrics: metrics ?? self.metrics,
      rowBuilder: rowBuilder ?? self.rowBuilder,
      headerBuilder: headerBuilder ?? self.headerBuilder,
      highlightBuilder: highlightBuilder ?? self.highlightBuilder,
      motion: motion ?? self.motion,
    );
  }

  @override
  GlassMenuStyle lerp(GlassMenuStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassMenuStyle(
      textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.textStyle,
        other.textStyle,
        t,
      ),
      destructiveColor: GlassDynamicColor.lerp(
        self.destructiveColor,
        other.destructiveColor,
        t,
      ),
      highlightColor: GlassDynamicColor.lerp(
        self.highlightColor,
        other.highlightColor,
        t,
      ),
      secondaryColor: GlassDynamicColor.lerp(
        self.secondaryColor,
        other.secondaryColor,
        t,
      ),
      disabledColor: GlassDynamicColor.lerp(
        self.disabledColor,
        other.disabledColor,
        t,
      ),
      separatorColor: GlassDynamicColor.lerp(
        self.separatorColor,
        other.separatorColor,
        t,
      ),
      paletteSelectionColor: GlassDynamicColor.lerp(
        self.paletteSelectionColor,
        other.paletteSelectionColor,
        t,
      ),
      metrics: t < 0.5 ? self.metrics : other.metrics,
      rowBuilder: t < 0.5 ? self.rowBuilder : other.rowBuilder,
      headerBuilder: t < 0.5 ? self.headerBuilder : other.headerBuilder,
      highlightBuilder: t < 0.5
          ? self.highlightBuilder
          : other.highlightBuilder,
      motion: GlassMenuMotionStyle.lerp(self.motion, other.motion, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassMenuStyle &&
        other.textStyle == self.textStyle &&
        other.destructiveColor == self.destructiveColor &&
        other.highlightColor == self.highlightColor &&
        other.secondaryColor == self.secondaryColor &&
        other.disabledColor == self.disabledColor &&
        other.separatorColor == self.separatorColor &&
        other.paletteSelectionColor == self.paletteSelectionColor &&
        other.metrics == self.metrics &&
        other.rowBuilder == self.rowBuilder &&
        other.headerBuilder == self.headerBuilder &&
        other.highlightBuilder == self.highlightBuilder &&
        other.motion == self.motion;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.textStyle,
      self.destructiveColor,
      self.highlightColor,
      self.secondaryColor,
      self.disabledColor,
      self.separatorColor,
      self.paletteSelectionColor,
      self.metrics,
      self.rowBuilder,
      self.headerBuilder,
      self.highlightBuilder,
      self.motion,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'textStyle',
        self.textStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'destructiveColor',
        self.destructiveColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'highlightColor',
        self.highlightColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'secondaryColor',
        self.secondaryColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'disabledColor',
        self.disabledColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'separatorColor',
        self.separatorColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'paletteSelectionColor',
        self.paletteSelectionColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassMenuMetrics>(
        'metrics',
        self.metrics,
        defaultValue: null,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassMenuRowBuilder>.has(
        'rowBuilder',
        self.rowBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassMenuHeaderBuilder>.has(
        'headerBuilder',
        self.headerBuilder,
      ),
    );
    properties.add(
      ObjectFlagProperty<GlassMenuHighlightBuilder>.has(
        'highlightBuilder',
        self.highlightBuilder,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassMenuMotionStyle>(
        'motion',
        self.motion,
        defaultValue: null,
      ),
    );
  }
}

mixin _$GlassMenuMotionStyle on Diagnosticable {
  GlassMenuMotionStyle get _self => this as GlassMenuMotionStyle;

  /// This style over [other]: a field this style leaves null comes from
  /// [other].
  GlassMenuMotionStyle merge(GlassMenuMotionStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassMenuMotionStyle(
      open: self.open ?? other.open,
      close: self.close ?? other.close,
      holdDelay: self.holdDelay ?? other.holdDelay,
      submenu: self.submenu ?? other.submenu,
      highlight: self.highlight ?? other.highlight,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassMenuMotionStyle copyWith({
    Spring? open,
    Spring? close,
    double? holdDelay,
    Spring? submenu,
    Spring? highlight,
  }) {
    final self = _self;
    return GlassMenuMotionStyle(
      open: open ?? self.open,
      close: close ?? self.close,
      holdDelay: holdDelay ?? self.holdDelay,
      submenu: submenu ?? self.submenu,
      highlight: highlight ?? self.highlight,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassMenuMotionStyle &&
        other.open == self.open &&
        other.close == self.close &&
        other.holdDelay == self.holdDelay &&
        other.submenu == self.submenu &&
        other.highlight == self.highlight;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.open,
      self.close,
      self.holdDelay,
      self.submenu,
      self.highlight,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Spring>('open', self.open, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<Spring>('close', self.close, defaultValue: null),
    );
    properties.add(
      DoubleProperty('holdDelay', self.holdDelay, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<Spring>('submenu', self.submenu, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<Spring>(
        'highlight',
        self.highlight,
        defaultValue: null,
      ),
    );
  }
}

GlassMenuMotionStyle? _$lerpGlassMenuMotionStyle(
  GlassMenuMotionStyle? a,
  GlassMenuMotionStyle? b,
  double t,
) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return GlassMenuMotionStyle(
    open: GlassStyle.lerpNullable(Spring.lerp)(a.open, b.open, t),
    close: GlassStyle.lerpNullable(Spring.lerp)(a.close, b.close, t),
    holdDelay: GlassStyle.lerpNullable(lerpDouble)(a.holdDelay, b.holdDelay, t),
    submenu: GlassStyle.lerpNullable(Spring.lerp)(a.submenu, b.submenu, t),
    highlight: GlassStyle.lerpNullable(Spring.lerp)(
      a.highlight,
      b.highlight,
      t,
    ),
  );
}
