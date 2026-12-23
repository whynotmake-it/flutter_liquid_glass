// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_view.dart';

mixin _$GlassTextViewStyle on GlassStyle<GlassTextViewStyle> {
  GlassTextViewStyle get _self => this as GlassTextViewStyle;

  @override
  GlassTextViewStyle merge(GlassTextViewStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassTextViewStyle(
      textStyle: GlassStyle.mergeStates(
        self.textStyle,
        other.textStyle,
        merge: GlassStyle.mergeTextStyles,
      ),
      cursorColor: GlassStyle.mergeStates(self.cursorColor, other.cursorColor),
      padding: self.padding ?? other.padding,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassTextViewStyle copyWith({
    WidgetStateProperty<TextStyle?>? textStyle,
    WidgetStateProperty<Color?>? cursorColor,
    EdgeInsetsGeometry? padding,
  }) {
    final self = _self;
    return GlassTextViewStyle(
      textStyle: textStyle ?? self.textStyle,
      cursorColor: cursorColor ?? self.cursorColor,
      padding: padding ?? self.padding,
    );
  }

  @override
  GlassTextViewStyle lerp(GlassTextViewStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassTextViewStyle(
      textStyle: WidgetStateProperty.lerp<TextStyle?>(
        self.textStyle,
        other.textStyle,
        t,
        GlassStyle.lerpNullable(TextStyle.lerp),
      ),
      cursorColor: WidgetStateProperty.lerp<Color?>(
        self.cursorColor,
        other.cursorColor,
        t,
        GlassDynamicColor.lerp,
      ),
      padding: GlassStyle.lerpNullable(EdgeInsetsGeometry.lerp)(
        self.padding,
        other.padding,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassTextViewStyle &&
        other.textStyle == self.textStyle &&
        other.cursorColor == self.cursorColor &&
        other.padding == self.padding;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(self.textStyle, self.cursorColor, self.padding);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<TextStyle?>>(
        'textStyle',
        self.textStyle,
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
      DiagnosticsProperty<EdgeInsetsGeometry>(
        'padding',
        self.padding,
        defaultValue: null,
      ),
    );
  }
}
