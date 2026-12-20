// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'page_control.dart';

mixin _$GlassPageControlStyle on GlassStyle<GlassPageControlStyle> {
  GlassPageControlStyle get _self => this as GlassPageControlStyle;

  @override
  GlassPageControlStyle merge(GlassPageControlStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassPageControlStyle(
      pageIndicatorColor: GlassStyle.mergeStates(
        self.pageIndicatorColor,
        other.pageIndicatorColor,
      ),
      currentPageIndicatorColor: GlassStyle.mergeStates(
        self.currentPageIndicatorColor,
        other.currentPageIndicatorColor,
      ),
      platterColor: GlassStyle.mergeStates(
        self.platterColor,
        other.platterColor,
      ),
      platterIndicatorColor: GlassStyle.mergeStates(
        self.platterIndicatorColor,
        other.platterIndicatorColor,
      ),
      focusColor: self.focusColor ?? other.focusColor,
      hoverColor: self.hoverColor ?? other.hoverColor,
      builder: self.builder ?? other.builder,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassPageControlStyle copyWith({
    WidgetStateProperty<Color?>? pageIndicatorColor,
    WidgetStateProperty<Color?>? currentPageIndicatorColor,
    WidgetStateProperty<Color?>? platterColor,
    WidgetStateProperty<Color?>? platterIndicatorColor,
    Color? focusColor,
    Color? hoverColor,
    GlassPageControlBuilder? builder,
  }) {
    final self = _self;
    return GlassPageControlStyle(
      pageIndicatorColor: pageIndicatorColor ?? self.pageIndicatorColor,
      currentPageIndicatorColor:
          currentPageIndicatorColor ?? self.currentPageIndicatorColor,
      platterColor: platterColor ?? self.platterColor,
      platterIndicatorColor:
          platterIndicatorColor ?? self.platterIndicatorColor,
      focusColor: focusColor ?? self.focusColor,
      hoverColor: hoverColor ?? self.hoverColor,
      builder: builder ?? self.builder,
    );
  }

  @override
  GlassPageControlStyle lerp(GlassPageControlStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassPageControlStyle(
      pageIndicatorColor: WidgetStateProperty.lerp<Color?>(
        self.pageIndicatorColor,
        other.pageIndicatorColor,
        t,
        GlassDynamicColor.lerp,
      ),
      currentPageIndicatorColor: WidgetStateProperty.lerp<Color?>(
        self.currentPageIndicatorColor,
        other.currentPageIndicatorColor,
        t,
        GlassDynamicColor.lerp,
      ),
      platterColor: WidgetStateProperty.lerp<Color?>(
        self.platterColor,
        other.platterColor,
        t,
        GlassDynamicColor.lerp,
      ),
      platterIndicatorColor: WidgetStateProperty.lerp<Color?>(
        self.platterIndicatorColor,
        other.platterIndicatorColor,
        t,
        GlassDynamicColor.lerp,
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
    return other is GlassPageControlStyle &&
        other.pageIndicatorColor == self.pageIndicatorColor &&
        other.currentPageIndicatorColor == self.currentPageIndicatorColor &&
        other.platterColor == self.platterColor &&
        other.platterIndicatorColor == self.platterIndicatorColor &&
        other.focusColor == self.focusColor &&
        other.hoverColor == self.hoverColor &&
        other.builder == self.builder;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.pageIndicatorColor,
      self.currentPageIndicatorColor,
      self.platterColor,
      self.platterIndicatorColor,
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
        'pageIndicatorColor',
        self.pageIndicatorColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'currentPageIndicatorColor',
        self.currentPageIndicatorColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'platterColor',
        self.platterColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'platterIndicatorColor',
        self.platterIndicatorColor,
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
      ObjectFlagProperty<GlassPageControlBuilder>.has('builder', self.builder),
    );
  }
}
