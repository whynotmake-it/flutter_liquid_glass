// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_field.dart';

mixin _$GlassSearchFieldStyle on GlassStyle<GlassSearchFieldStyle> {
  GlassSearchFieldStyle get _self => this as GlassSearchFieldStyle;

  @override
  GlassSearchFieldStyle merge(GlassSearchFieldStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassSearchFieldStyle(
      backgroundColor: GlassStyle.mergeStates(
        self.backgroundColor,
        other.backgroundColor,
      ),
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      placeholderColor: GlassStyle.mergeStates(
        self.placeholderColor,
        other.placeholderColor,
      ),
      iconColor: GlassStyle.mergeStates(self.iconColor, other.iconColor),
      cursorColor: GlassStyle.mergeStates(self.cursorColor, other.cursorColor),
      textStyle: GlassStyle.mergeStates(
        self.textStyle,
        other.textStyle,
        merge: GlassStyle.mergeTextStyles,
      ),
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassSearchFieldStyle copyWith({
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<Color?>? placeholderColor,
    WidgetStateProperty<Color?>? iconColor,
    WidgetStateProperty<Color?>? cursorColor,
    WidgetStateProperty<TextStyle?>? textStyle,
    Color? focusColor,
    Color? hoverColor,
    GlassSearchFieldBuilder? builder,
  }) {
    final self = _self;
    return GlassSearchFieldStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      placeholderColor: placeholderColor ?? self.placeholderColor,
      iconColor: iconColor ?? self.iconColor,
      cursorColor: cursorColor ?? self.cursorColor,
      textStyle: textStyle ?? self.textStyle,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassSearchFieldStyle lerp(GlassSearchFieldStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassSearchFieldStyle(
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
      placeholderColor: WidgetStateProperty.lerp<Color?>(
        self.placeholderColor,
        other.placeholderColor,
        t,
        GlassDynamicColor.lerp,
      ),
      iconColor: WidgetStateProperty.lerp<Color?>(
        self.iconColor,
        other.iconColor,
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
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
      builder: t < 0.5 ? self.builder : other.builder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassSearchFieldStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.foregroundColor == self.foregroundColor &&
        other.placeholderColor == self.placeholderColor &&
        other.iconColor == self.iconColor &&
        other.cursorColor == self.cursorColor &&
        other.textStyle == self.textStyle &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.foregroundColor,
      self.placeholderColor,
      self.iconColor,
      self.cursorColor,
      self.textStyle,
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
        'iconColor',
        self.iconColor,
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
      ObjectFlagProperty<GlassSearchFieldBuilder>.has('builder', self.builder),
    );
  }
}
