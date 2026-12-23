// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'picker.dart';

mixin _$GlassPickerStyle on GlassStyle<GlassPickerStyle> {
  GlassPickerStyle get _self => this as GlassPickerStyle;

  @override
  GlassPickerStyle merge(GlassPickerStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassPickerStyle(
      bandColor: self.bandColor ?? other.bandColor,
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassPickerStyle copyWith({
    Color? bandColor,
    TextStyle? textStyle,
    Color? focusColor,
    Color? hoverColor,
  }) {
    final self = _self;
    return GlassPickerStyle(
      bandColor: bandColor ?? self.bandColor,
      textStyle: textStyle ?? self.textStyle,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
    );
  }

  @override
  GlassPickerStyle lerp(GlassPickerStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassPickerStyle(
      bandColor: GlassDynamicColor.lerp(self.bandColor, other.bandColor, t),
      textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.textStyle,
        other.textStyle,
        t,
      ),
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassPickerStyle &&
        other.bandColor == self.bandColor &&
        other.textStyle == self.textStyle &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.bandColor,
      self.textStyle,
      self.focusColor,
      self.hoverColor,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>(
        'bandColor',
        self.bandColor,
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
  }
}
