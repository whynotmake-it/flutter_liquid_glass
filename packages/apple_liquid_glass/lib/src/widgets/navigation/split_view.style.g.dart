// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'split_view.dart';

mixin _$GlassSplitViewStyle on GlassStyle<GlassSplitViewStyle> {
  GlassSplitViewStyle get _self => this as GlassSplitViewStyle;

  @override
  GlassSplitViewStyle merge(GlassSplitViewStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassSplitViewStyle(
      primaryBackgroundColor:
          self.primaryBackgroundColor ?? other.primaryBackgroundColor,
      sidebarButtonStyle:
          self.sidebarButtonStyle?.merge(other.sidebarButtonStyle) ??
          other.sidebarButtonStyle,
      dividerStyle:
          self.dividerStyle?.merge(other.dividerStyle) ?? other.dividerStyle,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassSplitViewStyle copyWith({
    Color? primaryBackgroundColor,
    GlassBarItemStyle? sidebarButtonStyle,
    GlassColumnDividerStyle? dividerStyle,
  }) {
    final self = _self;
    return GlassSplitViewStyle(
      primaryBackgroundColor:
          primaryBackgroundColor ?? self.primaryBackgroundColor,
      sidebarButtonStyle: sidebarButtonStyle ?? self.sidebarButtonStyle,
      dividerStyle: dividerStyle ?? self.dividerStyle,
    );
  }

  @override
  GlassSplitViewStyle lerp(GlassSplitViewStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassSplitViewStyle(
      primaryBackgroundColor: GlassDynamicColor.lerp(
        self.primaryBackgroundColor,
        other.primaryBackgroundColor,
        t,
      ),
      sidebarButtonStyle: GlassBarItemStyle.lerp(
        self.sidebarButtonStyle,
        other.sidebarButtonStyle,
        t,
      ),
      dividerStyle: GlassStyle.lerpStyle(
        self.dividerStyle,
        other.dividerStyle,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassSplitViewStyle &&
        other.primaryBackgroundColor == self.primaryBackgroundColor &&
        other.sidebarButtonStyle == self.sidebarButtonStyle &&
        other.dividerStyle == self.dividerStyle;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.primaryBackgroundColor,
      self.sidebarButtonStyle,
      self.dividerStyle,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>(
        'primaryBackgroundColor',
        self.primaryBackgroundColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassBarItemStyle>(
        'sidebarButtonStyle',
        self.sidebarButtonStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<GlassColumnDividerStyle>(
        'dividerStyle',
        self.dividerStyle,
        defaultValue: null,
      ),
    );
  }
}
