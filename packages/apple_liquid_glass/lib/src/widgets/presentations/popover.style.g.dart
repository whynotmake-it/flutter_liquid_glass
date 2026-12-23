// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'popover.dart';

mixin _$GlassPopoverStyle on GlassStyle<GlassPopoverStyle> {
  GlassPopoverStyle get _self => this as GlassPopoverStyle;

  @override
  GlassPopoverStyle merge(GlassPopoverStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassPopoverStyle(
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      margin: self.margin ?? other.margin,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassPopoverStyle copyWith({
    TextStyle? textStyle,
    Color? backgroundColor,
    EdgeInsets? margin,
  }) {
    final self = _self;
    return GlassPopoverStyle(
      textStyle: textStyle ?? self.textStyle,
      backgroundColor: backgroundColor ?? self.backgroundColor,
      margin: margin ?? self.margin,
    );
  }

  @override
  GlassPopoverStyle lerp(GlassPopoverStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassPopoverStyle(
      textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.textStyle,
        other.textStyle,
        t,
      ),
      backgroundColor: GlassDynamicColor.lerp(
        self.backgroundColor,
        other.backgroundColor,
        t,
      ),
      margin: GlassStyle.lerpNullable(EdgeInsets.lerp)(
        self.margin,
        other.margin,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassPopoverStyle &&
        other.textStyle == self.textStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.margin == self.margin;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(self.textStyle, self.backgroundColor, self.margin);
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
        'backgroundColor',
        self.backgroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<EdgeInsets>(
        'margin',
        self.margin,
        defaultValue: null,
      ),
    );
  }
}
