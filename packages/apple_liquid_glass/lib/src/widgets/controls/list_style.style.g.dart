// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'list_style.dart';

mixin _$GlassListStyle on GlassStyle<GlassListStyle> {
  GlassListStyle get _self => this as GlassListStyle;

  @override
  GlassListStyle merge(GlassListStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassListStyle(
      backgroundColor: GlassStyle.mergeStates(
        self.backgroundColor,
        other.backgroundColor,
      ),
      overlayColor: GlassStyle.mergeStates(
        self.overlayColor,
        other.overlayColor,
      ),
      separatorColor: GlassStyle.mergeStates(
        self.separatorColor,
        other.separatorColor,
      ),
      foregroundColor: GlassStyle.mergeStates(
        self.foregroundColor,
        other.foregroundColor,
      ),
      secondaryColor: GlassStyle.mergeStates(
        self.secondaryColor,
        other.secondaryColor,
      ),
      iconColor: GlassStyle.mergeStates(self.iconColor, other.iconColor),
      disclosureColor: GlassStyle.mergeStates(
        self.disclosureColor,
        other.disclosureColor,
      ),
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      titleTextStyle:
          other.titleTextStyle?.merge(self.titleTextStyle) ??
          self.titleTextStyle,
      subtitleTextStyle:
          other.subtitleTextStyle?.merge(self.subtitleTextStyle) ??
          self.subtitleTextStyle,
      detailTextStyle:
          other.detailTextStyle?.merge(self.detailTextStyle) ??
          self.detailTextStyle,
      headerTextStyle:
          other.headerTextStyle?.merge(self.headerTextStyle) ??
          self.headerTextStyle,
      footerTextStyle:
          other.footerTextStyle?.merge(self.footerTextStyle) ??
          self.footerTextStyle,
      minRowHeight: self.minRowHeight ?? other.minRowHeight,
      contentPadding: self.contentPadding ?? other.contentPadding,
      separatorIndent: self.separatorIndent ?? other.separatorIndent,
      separatorEndIndent: self.separatorEndIndent ?? other.separatorEndIndent,
      sectionMargin: self.sectionMargin ?? other.sectionMargin,
      sectionSpacing: self.sectionSpacing ?? other.sectionSpacing,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassListStyle copyWith({
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? overlayColor,
    WidgetStateProperty<Color?>? separatorColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<Color?>? secondaryColor,
    WidgetStateProperty<Color?>? iconColor,
    WidgetStateProperty<Color?>? disclosureColor,
    Color? focusColor,
    Color? hoverColor,
    TextStyle? titleTextStyle,
    TextStyle? subtitleTextStyle,
    TextStyle? detailTextStyle,
    TextStyle? headerTextStyle,
    TextStyle? footerTextStyle,
    double? minRowHeight,
    EdgeInsetsGeometry? contentPadding,
    double? separatorIndent,
    double? separatorEndIndent,
    double? sectionMargin,
    double? sectionSpacing,
    GlassListRowBodyBuilder? builder,
  }) {
    final self = _self;
    return GlassListStyle(
      backgroundColor: backgroundColor ?? self.backgroundColor,
      overlayColor: overlayColor ?? self.overlayColor,
      separatorColor: separatorColor ?? self.separatorColor,
      foregroundColor: foregroundColor ?? self.foregroundColor,
      secondaryColor: secondaryColor ?? self.secondaryColor,
      iconColor: iconColor ?? self.iconColor,
      disclosureColor: disclosureColor ?? self.disclosureColor,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      titleTextStyle: titleTextStyle ?? self.titleTextStyle,
      subtitleTextStyle: subtitleTextStyle ?? self.subtitleTextStyle,
      detailTextStyle: detailTextStyle ?? self.detailTextStyle,
      headerTextStyle: headerTextStyle ?? self.headerTextStyle,
      footerTextStyle: footerTextStyle ?? self.footerTextStyle,
      minRowHeight: minRowHeight ?? self.minRowHeight,
      contentPadding: contentPadding ?? self.contentPadding,
      separatorIndent: separatorIndent ?? self.separatorIndent,
      separatorEndIndent: separatorEndIndent ?? self.separatorEndIndent,
      sectionMargin: sectionMargin ?? self.sectionMargin,
      sectionSpacing: sectionSpacing ?? self.sectionSpacing,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassListStyle lerp(GlassListStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassListStyle(
      backgroundColor: WidgetStateProperty.lerp<Color?>(
        self.backgroundColor,
        other.backgroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      overlayColor: WidgetStateProperty.lerp<Color?>(
        self.overlayColor,
        other.overlayColor,
        t,
        GlassDynamicColor.lerp,
      ),
      separatorColor: WidgetStateProperty.lerp<Color?>(
        self.separatorColor,
        other.separatorColor,
        t,
        GlassDynamicColor.lerp,
      ),
      foregroundColor: WidgetStateProperty.lerp<Color?>(
        self.foregroundColor,
        other.foregroundColor,
        t,
        GlassDynamicColor.lerp,
      ),
      secondaryColor: WidgetStateProperty.lerp<Color?>(
        self.secondaryColor,
        other.secondaryColor,
        t,
        GlassDynamicColor.lerp,
      ),
      iconColor: WidgetStateProperty.lerp<Color?>(
        self.iconColor,
        other.iconColor,
        t,
        GlassDynamicColor.lerp,
      ),
      disclosureColor: WidgetStateProperty.lerp<Color?>(
        self.disclosureColor,
        other.disclosureColor,
        t,
        GlassDynamicColor.lerp,
      ),
      focusColor: GlassDynamicColor.lerp(self.focusColor, other.focusColor, t),
      hoverColor: GlassDynamicColor.lerp(self.hoverColor, other.hoverColor, t),
      titleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.titleTextStyle,
        other.titleTextStyle,
        t,
      ),
      subtitleTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.subtitleTextStyle,
        other.subtitleTextStyle,
        t,
      ),
      detailTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.detailTextStyle,
        other.detailTextStyle,
        t,
      ),
      headerTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.headerTextStyle,
        other.headerTextStyle,
        t,
      ),
      footerTextStyle: GlassStyle.lerpNullable(TextStyle.lerp)(
        self.footerTextStyle,
        other.footerTextStyle,
        t,
      ),
      minRowHeight: GlassStyle.lerpNullable(lerpDouble)(
        self.minRowHeight,
        other.minRowHeight,
        t,
      ),
      contentPadding: GlassStyle.lerpNullable(EdgeInsetsGeometry.lerp)(
        self.contentPadding,
        other.contentPadding,
        t,
      ),
      separatorIndent: GlassStyle.lerpNullable(lerpDouble)(
        self.separatorIndent,
        other.separatorIndent,
        t,
      ),
      separatorEndIndent: GlassStyle.lerpNullable(lerpDouble)(
        self.separatorEndIndent,
        other.separatorEndIndent,
        t,
      ),
      sectionMargin: GlassStyle.lerpNullable(lerpDouble)(
        self.sectionMargin,
        other.sectionMargin,
        t,
      ),
      sectionSpacing: GlassStyle.lerpNullable(lerpDouble)(
        self.sectionSpacing,
        other.sectionSpacing,
        t,
      ),
      builder: t < 0.5 ? self.builder : other.builder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassListStyle &&
        other.backgroundColor == self.backgroundColor &&
        other.overlayColor == self.overlayColor &&
        other.separatorColor == self.separatorColor &&
        other.foregroundColor == self.foregroundColor &&
        other.secondaryColor == self.secondaryColor &&
        other.iconColor == self.iconColor &&
        other.disclosureColor == self.disclosureColor &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.titleTextStyle == self.titleTextStyle &&
        other.subtitleTextStyle == self.subtitleTextStyle &&
        other.detailTextStyle == self.detailTextStyle &&
        other.headerTextStyle == self.headerTextStyle &&
        other.footerTextStyle == self.footerTextStyle &&
        other.minRowHeight == self.minRowHeight &&
        other.contentPadding == self.contentPadding &&
        other.separatorIndent == self.separatorIndent &&
        other.separatorEndIndent == self.separatorEndIndent &&
        other.sectionMargin == self.sectionMargin &&
        other.sectionSpacing == self.sectionSpacing &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hashAll([
      self.backgroundColor,
      self.overlayColor,
      self.separatorColor,
      self.foregroundColor,
      self.secondaryColor,
      self.iconColor,
      self.disclosureColor,
      self.focusColor,
      self.hoverColor,
      self.titleTextStyle,
      self.subtitleTextStyle,
      self.detailTextStyle,
      self.headerTextStyle,
      self.footerTextStyle,
      self.minRowHeight,
      self.contentPadding,
      self.separatorIndent,
      self.separatorEndIndent,
      self.sectionMargin,
      self.sectionSpacing,
      self.builder,
    ]);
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
        'overlayColor',
        self.overlayColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'separatorColor',
        self.separatorColor,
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
        'secondaryColor',
        self.secondaryColor,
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
        'disclosureColor',
        self.disclosureColor,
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
      DiagnosticsProperty<TextStyle>(
        'titleTextStyle',
        self.titleTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'subtitleTextStyle',
        self.subtitleTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'detailTextStyle',
        self.detailTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'headerTextStyle',
        self.headerTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'footerTextStyle',
        self.footerTextStyle,
        defaultValue: null,
      ),
    );
    properties.add(
      DoubleProperty('minRowHeight', self.minRowHeight, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<EdgeInsetsGeometry>(
        'contentPadding',
        self.contentPadding,
        defaultValue: null,
      ),
    );
    properties.add(
      DoubleProperty(
        'separatorIndent',
        self.separatorIndent,
        defaultValue: null,
      ),
    );
    properties.add(
      DoubleProperty(
        'separatorEndIndent',
        self.separatorEndIndent,
        defaultValue: null,
      ),
    );
    properties.add(
      DoubleProperty('sectionMargin', self.sectionMargin, defaultValue: null),
    );
    properties.add(
      DoubleProperty('sectionSpacing', self.sectionSpacing, defaultValue: null),
    );
    properties.add(
      ObjectFlagProperty<GlassListRowBodyBuilder>.has('builder', self.builder),
    );
  }
}
