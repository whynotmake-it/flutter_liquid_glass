// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'typography.dart';

mixin _$GlassTextTheme on Diagnosticable {
  GlassTextTheme get _self => this as GlassTextTheme;

  /// This style over [other]: a field this style leaves null comes from
  /// [other].
  GlassTextTheme merge(GlassTextTheme? other) {
    final self = _self;
    if (other == null) return self;
    return GlassTextTheme(
      extraLargeTitle:
          other.extraLargeTitle?.merge(self.extraLargeTitle) ??
          self.extraLargeTitle,
      extraLargeTitle2:
          other.extraLargeTitle2?.merge(self.extraLargeTitle2) ??
          self.extraLargeTitle2,
      largeTitle: other.largeTitle?.merge(self.largeTitle) ?? self.largeTitle,
      title1: other.title1?.merge(self.title1) ?? self.title1,
      title2: other.title2?.merge(self.title2) ?? self.title2,
      title3: other.title3?.merge(self.title3) ?? self.title3,
      headline: other.headline?.merge(self.headline) ?? self.headline,
      body: other.body?.merge(self.body) ?? self.body,
      callout: other.callout?.merge(self.callout) ?? self.callout,
      subheadline:
          other.subheadline?.merge(self.subheadline) ?? self.subheadline,
      footnote: other.footnote?.merge(self.footnote) ?? self.footnote,
      caption1: other.caption1?.merge(self.caption1) ?? self.caption1,
      caption2: other.caption2?.merge(self.caption2) ?? self.caption2,
    );
  }

  /// A copy of this style with the given fields replaced.
  GlassTextTheme copyWith({
    TextStyle? extraLargeTitle,
    TextStyle? extraLargeTitle2,
    TextStyle? largeTitle,
    TextStyle? title1,
    TextStyle? title2,
    TextStyle? title3,
    TextStyle? headline,
    TextStyle? body,
    TextStyle? callout,
    TextStyle? subheadline,
    TextStyle? footnote,
    TextStyle? caption1,
    TextStyle? caption2,
  }) {
    final self = _self;
    return GlassTextTheme(
      extraLargeTitle: extraLargeTitle ?? self.extraLargeTitle,
      extraLargeTitle2: extraLargeTitle2 ?? self.extraLargeTitle2,
      largeTitle: largeTitle ?? self.largeTitle,
      title1: title1 ?? self.title1,
      title2: title2 ?? self.title2,
      title3: title3 ?? self.title3,
      headline: headline ?? self.headline,
      body: body ?? self.body,
      callout: callout ?? self.callout,
      subheadline: subheadline ?? self.subheadline,
      footnote: footnote ?? self.footnote,
      caption1: caption1 ?? self.caption1,
      caption2: caption2 ?? self.caption2,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    final self = _self;
    return other is GlassTextTheme &&
        other.extraLargeTitle == self.extraLargeTitle &&
        other.extraLargeTitle2 == self.extraLargeTitle2 &&
        other.largeTitle == self.largeTitle &&
        other.title1 == self.title1 &&
        other.title2 == self.title2 &&
        other.title3 == self.title3 &&
        other.headline == self.headline &&
        other.body == self.body &&
        other.callout == self.callout &&
        other.subheadline == self.subheadline &&
        other.footnote == self.footnote &&
        other.caption1 == self.caption1 &&
        other.caption2 == self.caption2;
  }

  @override
  int get hashCode {
    final self = _self;
    return Object.hash(
      self.extraLargeTitle,
      self.extraLargeTitle2,
      self.largeTitle,
      self.title1,
      self.title2,
      self.title3,
      self.headline,
      self.body,
      self.callout,
      self.subheadline,
      self.footnote,
      self.caption1,
      self.caption2,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    final self = _self;
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'extraLargeTitle',
        self.extraLargeTitle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'extraLargeTitle2',
        self.extraLargeTitle2,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'largeTitle',
        self.largeTitle,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>('title1', self.title1, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>('title2', self.title2, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>('title3', self.title3, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'headline',
        self.headline,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>('body', self.body, defaultValue: null),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'callout',
        self.callout,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'subheadline',
        self.subheadline,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'footnote',
        self.footnote,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'caption1',
        self.caption1,
        defaultValue: null,
      ),
    );
    properties.add(
      DiagnosticsProperty<TextStyle>(
        'caption2',
        self.caption2,
        defaultValue: null,
      ),
    );
  }
}

GlassTextTheme? _$lerpGlassTextTheme(
  GlassTextTheme? a,
  GlassTextTheme? b,
  double t,
) {
  if (a == b) return a;
  if (a == null || b == null) return t < 0.5 ? a : b;
  return GlassTextTheme(
    extraLargeTitle: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.extraLargeTitle,
      b.extraLargeTitle,
      t,
    ),
    extraLargeTitle2: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.extraLargeTitle2,
      b.extraLargeTitle2,
      t,
    ),
    largeTitle: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.largeTitle,
      b.largeTitle,
      t,
    ),
    title1: GlassStyle.lerpNullable(TextStyle.lerp)(a.title1, b.title1, t),
    title2: GlassStyle.lerpNullable(TextStyle.lerp)(a.title2, b.title2, t),
    title3: GlassStyle.lerpNullable(TextStyle.lerp)(a.title3, b.title3, t),
    headline: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.headline,
      b.headline,
      t,
    ),
    body: GlassStyle.lerpNullable(TextStyle.lerp)(a.body, b.body, t),
    callout: GlassStyle.lerpNullable(TextStyle.lerp)(a.callout, b.callout, t),
    subheadline: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.subheadline,
      b.subheadline,
      t,
    ),
    footnote: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.footnote,
      b.footnote,
      t,
    ),
    caption1: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.caption1,
      b.caption1,
      t,
    ),
    caption2: GlassStyle.lerpNullable(TextStyle.lerp)(
      a.caption2,
      b.caption2,
      t,
    ),
  );
}
