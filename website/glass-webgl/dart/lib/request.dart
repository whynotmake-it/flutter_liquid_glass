import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/painting.dart';

typedef Json = Map<String, Object?>;

double? _number(Object? value) => (value as num?)?.toDouble();

Color colorOf(Object? value) => switch (value) {
  [final num r, final num g, final num b, final num a] => Color.from(
    alpha: a.toDouble(),
    red: r.toDouble(),
    green: g.toDouble(),
    blue: b.toDouble(),
  ),
  _ => const Color(0x00000000),
};

final class RequestedShape {
  const RequestedShape({
    required this.outline,
    required this.rect,
    required this.tint,
    required this.visibility,
  });

  factory RequestedShape.of(Json json) => RequestedShape(
    outline: _outlineOf(json),
    rect: Rect.fromLTWH(
      _number(json['x'])!,
      _number(json['y'])!,
      _number(json['width'])!,
      _number(json['height'])!,
    ),
    tint: json['tint'] == null ? null : colorOf(json['tint']),
    visibility: _number(json['visibility']) ?? 1,
  );

  final LiquidShape outline;
  final Rect rect;
  final Color? tint;
  final double visibility;
}

LiquidShape _outlineOf(Json json) {
  final radius = _number(json['radius']) ?? 0;
  return switch (json['shape']) {
    'oval' => const LiquidOval(),
    'rectangle' => LiquidRoundedRectangle(radius: radius),
    'superellipse' => switch ((
      _number(json['topRadius']),
      _number(json['bottomRadius']),
    )) {
      (null, null) => LiquidRoundedSuperellipse(radius: radius),
      (final top, final bottom) => LiquidRoundedSuperellipse.vertical(
        top: top ?? radius,
        bottom: bottom ?? radius,
      ),
    },
    'capsule' || null => LiquidRoundedSuperellipse.capsule,
    final other => throw ArgumentError.value(other, 'shape'),
  };
}

LiquidGlassThemeData themeOf(Json json) => LiquidGlassThemeData(
  brightness: json['brightness'] == 'dark' ? Brightness.dark : Brightness.light,
  highContrast: json['highContrast'] as bool? ?? false,
  sliderPosition: _number(json['sliderPosition']) ?? 0,
  reduceTransparency: json['reduceTransparency'] as bool? ?? false,
  reduceMotion: json['reduceMotion'] as bool? ?? false,
);

LiquidGlassSettings settingsOf(Json json) {
  final amount = _number(json['lift'] ?? json['open']) ?? 1;
  return switch (json['kind']) {
    'regular' || null => LiquidGlassSettings.ios27Regular(
      castsShadow: json['castsShadow'] as bool? ?? true,
    ),
    'clear' => const LiquidGlassSettings.ios27Clear(),
    'lens' => LiquidGlassSettings.ios27Lens(lift: amount),
    'switchThumb' => LiquidGlassSettings.ios27SwitchThumb(lift: amount),
    'sliderThumb' => LiquidGlassSettings.ios27SliderThumb(lift: amount),
    'loupe' => LiquidGlassSettings.ios27Loupe(open: amount),
    'custom' => _customOf(json),
    final other => throw ArgumentError.value(other, 'kind'),
  };
}

LiquidGlassSettings _customOf(Json json) {
  final lens = json['lens'] as Json? ?? const {};
  return LiquidGlassSettings.custom(
    colorModel: _colorModelOf(json['colorModel'] as Json? ?? const {}),
    refractionHeight: _number(json['refractionHeight']) ?? 20,
    refractionAmount: _number(json['refractionAmount']) ?? 60,
    refractionFitsShape: json['refractionFitsShape'] as bool? ?? true,
    lens: LiquidGlassLens(
      pull: _number(lens['pull']) ?? 0,
      pullDepth: _number(lens['pullDepth']) ?? 0,
      shrink: _number(lens['shrink']) ?? 0,
      aberration: _number(lens['aberration']) ?? 0,
      aberrationDepth: _number(lens['aberrationDepth']) ?? 0,
      dispersion: _number(lens['dispersion']) ?? 0,
    ),
    blur: _number(json['blur']),
    shadows: [
      for (final shadow in json['shadows'] as List<Object?>? ?? const [])
        if (shadow is Json)
          LiquidGlassShadow(
            color: colorOf(shadow['color']),
            offset: Offset(
              _number(shadow['x']) ?? 0,
              _number(shadow['y']) ?? 0,
            ),
            blurRadius: _number(shadow['blurRadius']) ?? 0,
            spreadRadius: _number(shadow['spreadRadius']) ?? 0,
          ),
    ],
  );
}

LiquidGlassColorModel _colorModelOf(Json json) => switch (json['kind']) {
  'direct' => LiquidGlassColorModel.direct(
    saturation: _number(json['saturation']) ?? 1,
    transmissionGamma: _number(json['transmissionGamma']) ?? 1,
    vibrancy: _number(json['vibrancy']) ?? 0,
    glintStrength: _number(json['glintStrength']),
    contourStrength: _number(json['contourStrength']),
    contourDirectionality: _number(json['contourDirectionality']),
    bevelShadowStrength: _number(json['bevelShadowStrength']),
  ),
  'regular' || null => const LiquidGlassColorModel.ios27Regular(),
  'clear' => const LiquidGlassColorModel.ios27Clear(),
  'lens' => const LiquidGlassColorModel.ios27Lens(),
  'smallLens' => const LiquidGlassColorModel.ios27SmallLens(),
  final other => throw ArgumentError.value(other, 'colorModel.kind'),
};
