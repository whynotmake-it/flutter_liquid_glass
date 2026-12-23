// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'column_divider.dart';

mixin _$GlassColumnDividerStyle on GlassStyle<GlassColumnDividerStyle> {
  GlassColumnDividerStyle get _self => this as GlassColumnDividerStyle;

  @override
  GlassColumnDividerStyle merge(GlassColumnDividerStyle? other) {
    final self = _self;
    if (other == null) return self;
    return GlassColumnDividerStyle(
      grabberColor: GlassStyle.mergeStates(
        self.grabberColor,
        other.grabberColor,
      ),
      grabberSize: self.grabberSize ?? other.grabberSize,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassColumnDividerStyle copyWith({
    WidgetStateProperty<Color?>? grabberColor,
    Size? grabberSize,
  }) {
    final self = _self;
    return GlassColumnDividerStyle(
      grabberColor: grabberColor ?? self.grabberColor,
      grabberSize: grabberSize ?? self.grabberSize,
    );
  }

  @override
  GlassColumnDividerStyle lerp(GlassColumnDividerStyle? other, double t) {
    final self = _self;
    if (other == null || self == other) return self;
    return GlassColumnDividerStyle(
      grabberColor: WidgetStateProperty.lerp<Color?>(
        self.grabberColor,
        other.grabberColor,
        t,
        GlassDynamicColor.lerp,
      ),
      grabberSize: GlassStyle.lerpNullable(Size.lerp)(
        self.grabberSize,
        other.grabberSize,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassColumnDividerStyle &&
        other.grabberColor == self.grabberColor &&
        other.grabberSize == self.grabberSize;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(self.grabberColor, self.grabberSize);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<WidgetStateProperty<Color?>>(
        'grabberColor',
        self.grabberColor,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Size>(
        'grabberSize',
        self.grabberSize,
        defaultValue: null,
      ),
    );
  }
}
