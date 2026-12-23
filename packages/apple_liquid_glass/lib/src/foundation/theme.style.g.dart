// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme.dart';

mixin _$GlassColorScheme on Diagnosticable {
  GlassColorScheme get _self => this as GlassColorScheme;

  /// This style over [other]: a field this style leaves null comes from
  /// [other].
  GlassColorScheme merge(GlassColorScheme? other) {
    final self = _self;
    if (other == null) return self;
    return GlassColorScheme(
      label: self.label ?? other.label,
      secondaryLabel: self.secondaryLabel ?? other.secondaryLabel,
      tertiaryLabel: self.tertiaryLabel ?? other.tertiaryLabel,
      quaternaryLabel: self.quaternaryLabel ?? other.quaternaryLabel,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassColorScheme copyWith({
    Color? label,
    Color? secondaryLabel,
    Color? tertiaryLabel,
    Color? quaternaryLabel,
  }) {
    final self = _self;
    return GlassColorScheme(
      label: label ?? self.label,
      secondaryLabel: secondaryLabel ?? self.secondaryLabel,
      tertiaryLabel: tertiaryLabel ?? self.tertiaryLabel,
      quaternaryLabel: quaternaryLabel ?? self.quaternaryLabel,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassColorScheme &&
        other.label == self.label &&
        other.secondaryLabel == self.secondaryLabel &&
        other.tertiaryLabel == self.tertiaryLabel &&
        other.quaternaryLabel == self.quaternaryLabel;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.label,
      self.secondaryLabel,
      self.tertiaryLabel,
      self.quaternaryLabel,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<Color>('label', self.label, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'secondaryLabel',
        self.secondaryLabel,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'tertiaryLabel',
        self.tertiaryLabel,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<Color>(
        'quaternaryLabel',
        self.quaternaryLabel,
        defaultValue: null,
      ),
    );
  }
}

GlassColorScheme? _$lerpGlassColorScheme(
  GlassColorScheme? a,
  GlassColorScheme? b,
  double t,
) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return GlassColorScheme(
    label: GlassDynamicColor.lerp(a.label, b.label, t),
    secondaryLabel: GlassDynamicColor.lerp(
      a.secondaryLabel,
      b.secondaryLabel,
      t,
    ),
    tertiaryLabel: GlassDynamicColor.lerp(a.tertiaryLabel, b.tertiaryLabel, t),
    quaternaryLabel: GlassDynamicColor.lerp(
      a.quaternaryLabel,
      b.quaternaryLabel,
      t,
    ),
  );
}
