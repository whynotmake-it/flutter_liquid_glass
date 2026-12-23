// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_field.dart';

mixin _$GlassTextFieldStyle on GlassStyle<GlassTextFieldStyle> {
  GlassTextFieldStyle get _self => this as GlassTextFieldStyle;

  @override
  GlassTextFieldStyle merge(GlassTextFieldStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassTextFieldStyle(
      backgroundColor: GlassStyle.mergeStates(
        self.backgroundColor,
        other.backgroundColor,
      ),
      borderColor: GlassStyle.mergeStates(self.borderColor, other.borderColor),
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      placeholderColor: GlassStyle.mergeStates(
        self.placeholderColor,
        other.placeholderColor,
      ),
      cursorColor: GlassStyle.mergeStates(self.cursorColor, other.cursorColor),
      textStyle: GlassStyle.mergeStates(
        self.textStyle,
        other.textStyle,
        merge: GlassStyle.mergeTextStyles,
      ),
      errorColor: self.errorColor ?? other.errorColor,
      borderStyle: self.borderStyle ?? other.borderStyle,
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassTextFieldStyle copyWith({
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? borderColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<Color?>? placeholderColor,
    WidgetStateProperty<Color?>? cursorColor,
    WidgetStateProperty<TextStyle?>? textStyle,
    Color? errorColor,
    GlassTextFieldBorderStyle? borderStyle,
    Color? focusColor,
    Color? hoverColor,
    GlassTextFieldBuilder? builder,
  }) {
    final self = _self;
    return GlassTextFieldStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      borderColor: borderColor ?? self.borderColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      placeholderColor: placeholderColor ?? self.placeholderColor,
      cursorColor: cursorColor ?? self.cursorColor,
      textStyle: textStyle ?? self.textStyle,
      errorColor: errorColor ?? self.errorColor,
      borderStyle: borderStyle ?? self.borderStyle,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassTextFieldStyle lerp(GlassTextFieldStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassTextFieldStyle(
      backgroundColor: WidgetStateProperty.lerp<Color?>(
        self.backgroundColor,
        other.backgroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      borderColor: WidgetStateProperty.lerp<Color?>(
        self.borderColor,
        other.borderColor,
        t,
        GlassDynamicColor.lerp,
      ),
      foregroundColor: WidgetStateProperty.lerp<Color?>(
        self.foregroundColor,
        other.foregroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      placeholderColor: WidgetStateProperty.lerp<Color?>(
        self.placeholderColor,
        other.placeholderColor,
        t,
        GlassDynamicColor.lerp,
      ),
      cursorColor: WidgetStateProperty.lerp<Color?>(
        self.cursorColor,
        other.cursorColor,
        t,
        GlassDynamicColor.lerp,
      ),
      textStyle: WidgetStateProperty.lerp<TextStyle?>(
        self.textStyle,
        other.textStyle,
        t,
        GlassStyle.lerpNullable(TextStyle.lerp),
      ),
      errorColor: GlassDynamicColor.lerp(self.errorColor, other.errorColor, t),
      borderStyle: t < 0.5 ? self.borderStyle : other.borderStyle,
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
      builder: t < 0.5 ? self.builder : other.builder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassTextFieldStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.borderColor == self.borderColor &&
        other.foregroundColor == self.foregroundColor &&
        other.placeholderColor == self.placeholderColor &&
        other.cursorColor == self.cursorColor &&
        other.textStyle == self.textStyle &&
        other.errorColor == self.errorColor &&
        other.borderStyle == self.borderStyle &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.borderColor,
      self.foregroundColor,
      self.placeholderColor,
      self.cursorColor,
      self.textStyle,
      self.errorColor,
      self.borderStyle,
      self.focusColor,
      self.hoverColor,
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
        'borderColor',
        self.borderColor,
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
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'placeholderColor',
        self.placeholderColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'cursorColor',
        self.cursorColor,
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
        'errorColor',
        self.errorColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassTextFieldBorderStyle>(
        'borderStyle',
        self.borderStyle,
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
      ObjectFlagProperty<GlassTextFieldBuilder>.has('builder', self.builder),
    );
  }
}
