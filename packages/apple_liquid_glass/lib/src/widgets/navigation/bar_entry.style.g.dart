// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bar_entry.dart';

mixin _$GlassBarItemStyle on Diagnosticable {
  GlassBarItemStyle get _self => this as GlassBarItemStyle;

  /// This style over [other]: a field this style leaves null comes from
  /// [other].
  GlassBarItemStyle merge(GlassBarItemStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassBarItemStyle(
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      prominentColor: self.prominentColor ?? other.prominentColor,
      prominentForegroundColor:
          self.prominentForegroundColor ?? other.prominentForegroundColor,
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassBarItemStyle copyWith({
    WidgetStateProperty<Color?>? foregroundColor,
    Color? prominentColor,
    Color? prominentForegroundColor,
    TextStyle? textStyle,
  }) {
    final self = _self;
    return GlassBarItemStyle(
      foregroundColor: foregroundColor ?? self.foregroundColor,
      prominentColor: prominentColor ?? self.prominentColor,
      prominentForegroundColor:
          prominentForegroundColor ?? self.prominentForegroundColor,
      textStyle: textStyle ?? self.textStyle,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassBarItemStyle &&
        other.foregroundColor == self.foregroundColor &&
        other.prominentColor == self.prominentColor &&
        other.prominentForegroundColor == self.prominentForegroundColor &&
        other.textStyle == self.textStyle;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.foregroundColor,
      self.prominentColor,
      self.prominentForegroundColor,
      self.textStyle,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'foregroundColor',
        self.foregroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'prominentColor',
        self.prominentColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'prominentForegroundColor',
        self.prominentForegroundColor,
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
  }
}

GlassBarItemStyle? _$lerpGlassBarItemStyle(
  GlassBarItemStyle? a,
  GlassBarItemStyle? b,
  double t,
) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return GlassBarItemStyle(
    foregroundColor: WidgetStateProperty.lerp<Color?>(
      a.foregroundColor,
      b.foregroundColor,
      t,
      GlassDynamicColor.lerp,
    ),
    prominentColor: GlassDynamicColor.lerp(
      a.prominentColor,
      b.prominentColor,
      t,
    ),
    prominentForegroundColor: GlassDynamicColor.lerp(
      a.prominentForegroundColor,
      b.prominentForegroundColor,
      t,
    ),
    textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.textStyle,
      b.textStyle,
      t,
    ),
  );
}
