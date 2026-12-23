// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tab_scaffold.dart';

mixin _$GlassTabSidebarStyle on GlassStyle<GlassTabSidebarStyle> {
  GlassTabSidebarStyle get _self => this as GlassTabSidebarStyle;

  @override
  GlassTabSidebarStyle merge(GlassTabSidebarStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassTabSidebarStyle(
      backgroundColor: self.backgroundColor ?? other.backgroundColor,
      separatorColor: self.separatorColor ?? other.separatorColor,
      indicatorColor: self.indicatorColor ?? other.indicatorColor,
      quietIndicatorColor:
          self.quietIndicatorColor ?? other.quietIndicatorColor,
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      iconColor: GlassStyle.mergeStates(self.iconColor, other.iconColor),
      overlayColor: GlassStyle.mergeStates(
        self.overlayColor,
        other.overlayColor,
      ),
      textStyle: GlassStyle.mergeStates(
        self.textStyle,
        other.textStyle,
        merge: GlassStyle.mergeTextStyles,
      ),
      iconSize: self.iconSize ?? other.iconSize,
      rowHeight: self.rowHeight ?? other.rowHeight,
      padding: self.padding ?? other.padding,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassTabSidebarStyle copyWith({
    Color? backgroundColor,
    Color? separatorColor,
    Color? indicatorColor,
    Color? quietIndicatorColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<Color?>? iconColor,
    WidgetStateProperty<Color?>? overlayColor,
    WidgetStateProperty<TextStyle?>? textStyle,
    double? iconSize,
    double? rowHeight,
    EdgeInsetsDirectional? padding,
  }) {
    final self = _self;
    return GlassTabSidebarStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      separatorColor: separatorColor ?? self.separatorColor,
      indicatorColor: indicatorColor ?? self.indicatorColor,
      quietIndicatorColor: quietIndicatorColor ?? self.quietIndicatorColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      iconColor: iconColor ?? self.iconColor,
      overlayColor: overlayColor ?? self.overlayColor,
      textStyle: textStyle ?? self.textStyle,
      iconSize: iconSize ?? self.iconSize,
      rowHeight: rowHeight ?? self.rowHeight,
      padding: padding ?? self.padding,
    );
  }

  @override
  GlassTabSidebarStyle lerp(GlassTabSidebarStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassTabSidebarStyle(
      backgroundColor: GlassDynamicColor.lerp(
        self.backgroundColor,
        other.backgroundColor,
        t,
      ),
      separatorColor: GlassDynamicColor.lerp(
        self.separatorColor,
        other.separatorColor,
        t,
      ),
      indicatorColor: GlassDynamicColor.lerp(
        self.indicatorColor,
        other.indicatorColor,
        t,
      ),
      quietIndicatorColor: GlassDynamicColor.lerp(
        self.quietIndicatorColor,
        other.quietIndicatorColor,
        t,
      ),
      foregroundColor: WidgetStateProperty.lerp<Color?>(
        self.foregroundColor,
        other.foregroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      iconColor: WidgetStateProperty.lerp<Color?>(
        self.iconColor,
        other.iconColor,
        t,
        GlassDynamicColor.lerp,
      ),
      overlayColor: WidgetStateProperty.lerp<Color?>(
        self.overlayColor,
        other.overlayColor,
        t,
        GlassDynamicColor.lerp,
      ),
      textStyle: WidgetStateProperty.lerp<TextStyle?>(
        self.textStyle,
        other.textStyle,
        t,
        GlassStyle.lerpNullable(TextStyle.lerp),
      ),
      iconSize: GlassStyle.lerpNullable(lerpDouble)(
        self.iconSize,
        other.iconSize,
        t,
      ),
      rowHeight: GlassStyle.lerpNullable(lerpDouble)(
        self.rowHeight,
        other.rowHeight,
        t,
      ),
      padding: GlassStyle.lerpNullable(EdgeInsetsDirectional.lerp)(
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
    return other is GlassTabSidebarStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.separatorColor == self.separatorColor &&
        other.indicatorColor == self.indicatorColor &&
        other.quietIndicatorColor == self.quietIndicatorColor &&
        other.foregroundColor == self.foregroundColor &&
        other.iconColor == self.iconColor &&
        other.overlayColor == self.overlayColor &&
        other.textStyle == self.textStyle &&
        other.iconSize == self.iconSize &&
        other.rowHeight == self.rowHeight &&
        other.padding == self.padding;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.backgroundColor,
      self.separatorColor,
      self.indicatorColor,
      self.quietIndicatorColor,
      self.foregroundColor,
      self.iconColor,
      self.overlayColor,
      self.textStyle,
      self.iconSize,
      self.rowHeight,
      self.padding,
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
        'separatorColor',
        self.separatorColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'indicatorColor',
        self.indicatorColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'quietIndicatorColor',
        self.quietIndicatorColor,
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
        'iconColor',
        self.iconColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'overlayColor',
        self.overlayColor,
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
      DoubleProperty('iconSize', self.iconSize, defaultValue: null),
    );
    properties.add(
      DoubleProperty('rowHeight', self.rowHeight, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<EdgeInsetsDirectional>(
        'padding',
        self.padding,
        defaultValue: null,
      ),
    );
  }
}
