// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swipe_actions.dart';

mixin _$GlassSwipeActionsStyle on GlassStyle<GlassSwipeActionsStyle> {
  GlassSwipeActionsStyle get _self => this as GlassSwipeActionsStyle;

  @override
  GlassSwipeActionsStyle merge(GlassSwipeActionsStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassSwipeActionsStyle(
      swipedColor: self.swipedColor ?? other.swipedColor,
      revealColor: self.revealColor ?? other.revealColor,
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      destructiveBackgroundColor:
          self.destructiveBackgroundColor ?? other.destructiveBackgroundColor,
      foregroundColor: self.foregroundColor ?? other.foregroundColor,
      textStyle: other.textStyle?.merge(self.textStyle) ?? self.textStyle,
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassSwipeActionsStyle copyWith({
    Color? swipedColor,
    Color? revealColor,
    Color? backgroundColor,
    Color? destructiveBackgroundColor,
    Color? foregroundColor,
    TextStyle? textStyle,
    Color? focusColor,
    Color? hoverColor,
    GlassSwipeActionBuilder? builder,
  }) {
    final self = _self;
    return GlassSwipeActionsStyle(
      swipedColor: swipedColor ?? self.swipedColor,
      revealColor: revealColor ?? self.revealColor,
      backgroundColor: backgroundColor ?? self.backgroundColor,
      destructiveBackgroundColor:
          destructiveBackgroundColor ?? self.destructiveBackgroundColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      textStyle: textStyle ?? self.textStyle,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassSwipeActionsStyle lerp(GlassSwipeActionsStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassSwipeActionsStyle(
      swipedColor: GlassDynamicColor.lerp(
        self.swipedColor,
        other.swipedColor,
        t,
      ),
      revealColor: GlassDynamicColor.lerp(
        self.revealColor,
        other.revealColor,
        t,
      ),
      backgroundColor: GlassDynamicColor.lerp(
        self.backgroundColor,
        other.backgroundColor,
        t,
      ),
      destructiveBackgroundColor: GlassDynamicColor.lerp(
        self.destructiveBackgroundColor,
        other.destructiveBackgroundColor,
        t,
      ),
      foregroundColor: GlassDynamicColor.lerp(
        self.foregroundColor,
        other.foregroundColor,
        t,
      ),
      textStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.textStyle,
        other.textStyle,
        t,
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
    return other is GlassSwipeActionsStyle &&
        other.swipedColor == self.swipedColor &&
        other.revealColor == self.revealColor &&
        other.backgroundColor == self.backgroundColor &&
        other.destructiveBackgroundColor == self.destructiveBackgroundColor &&
        other.foregroundColor == self.foregroundColor &&
        other.textStyle == self.textStyle &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.swipedColor,
      self.revealColor,
      self.backgroundColor,
      self.destructiveBackgroundColor,
      self.foregroundColor,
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
      DiagnosticsProperty<Color>(
        'swipedColor',
        self.swipedColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'revealColor',
        self.revealColor,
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
      DiagnosticsProperty<Color>(
        'destructiveBackgroundColor',
        self.destructiveBackgroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'foregroundColor',
        self.foregroundColor,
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
    properties.add(
      ObjectFlagProperty<GlassSwipeActionBuilder>.has('builder', self.builder),
    );
  }
}
