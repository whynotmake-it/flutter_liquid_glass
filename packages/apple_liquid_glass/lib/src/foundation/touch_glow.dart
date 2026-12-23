import 'dart:math' as math;

import 'package:apple_liquid_glass/src/foundation/colors.dart';
import 'package:apple_liquid_glass/src/foundation/glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The glow a finger raises on a pressed glass surface, in one frame.
///
/// UIKit lights a pressed glass surface with two glows of its flex
/// interaction, both color matrices over what lies behind them rather than
/// paint of their own: a wash across the whole surface that adds [wash] to
/// every color channel, and a soft spot under the finger, most at [center]
/// and fading as a Gaussian of standard deviation [sigma]. Both stay
/// inside the surface's shape and under its content, and clamp at white.
/// How much the spot brightens is the glass's own: a renderer reads it from
/// the surface's glass with [gainOn]. The liquid renderer draws the glow on
/// the surface's glass, real or fake; the flat renderer, and the liquid one
/// wherever it draws a surface flat (a track, an outlined body in a group
/// or without a field), draws none.
///
/// UIKit: the glow under a finger on interactive glass. SwiftUI:
/// `.glassEffect(.regular.interactive())`.
///
/// See also:
///
///  * `GlassFrame.glow`, which carries it to a surface.
///  * `GlassSurface.interactive`, a surface that a touch lights.
///  * `GlassHighlights`, whose hover response is a share of its wash.
@immutable
class const GlassTouchGlow({
  /// How much every color channel rises across the whole surface, in
  /// `[0, 1]` units.
  required final double wash,

  /// The center of the spot, in the body's own coordinates.
  required final Offset center,

  /// The standard deviation of the spot's falloff, in pixels.
  required final double sigma,

  /// How strongly the spot lights its center, as a share of the glass's
  /// own spot gain.
  required final double spot,
}) {
  /// Creates a glow description.
  this;

  /// How much the spot brightens its center on [glass] in [brightness]:
  /// there the channels are multiplied by `1 + gainOn(glass, brightness)`.
  double gainOn(Glass glass, Brightness brightness) =>
      spot *
      TouchGlowGain.spotGainFor(
        brightness,
        tint: glass.tint,
        clear: glass.isClear,
      );

  /// The same glow with its [center] moved by [offset].
  GlassTouchGlow shift(Offset offset) => GlassTouchGlow(
    wash: wash,
    center: center + offset,
    sigma: sigma,
    spot: spot,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassTouchGlow &&
      other.wash == wash &&
      other.center == center &&
      other.sigma == sigma &&
      other.spot == spot;

  @override
  int get hashCode => Object.hash(wash, center, sigma, spot);

  @override
  String toString() =>
      'GlassTouchGlow(wash: $wash, center: $center, sigma: $sigma, '
      'spot: $spot)';
}

/// How much a touch glow's spot brightens each glass, from the glow's white
/// levels.
///
/// Measured (glass-button passport, "API gaps").
@internal
abstract final class TouchGlowGain() {
  /// The gain of the spot's color matrix over a gray backdrop, less one: 3 in
  /// the dark appearance, 0.667 in the light one.
  ///
  /// They are the color-dodge gains `1 / (1 - white) - 1` of the glow's white
  /// levels on iOS 27, 0.75 (dark) and 0.4 (light).
  static double spotGain(Brightness brightness) => switch (brightness) {
    Brightness.dark => 3,
    Brightness.light => 0.667,
  };

  /// The glow white level of clear glass in both appearances.
  static const double _clearGlassWhite = 0.7;

  /// The glow white level of tinted glass over the tint's luma: it runs from
  /// [_tintWhiteFrom] to [_tintWhiteTo] by luma to the power
  /// [_tintLuminanceExponent].
  static const double _tintWhiteFrom = 0.7;

  /// See [_tintWhiteFrom].
  static const double _tintWhiteTo = 0.25;

  /// See [_tintWhiteFrom].
  static const double _tintLuminanceExponent = 1.25;

  /// The gain less one of a spot with color-dodge white level [white].
  static double _spotGainOfWhite(double white) => 1 / (1 - white) - 1;

  /// The spot's gain less one for a glass surface: tinted glass by its [tint]'s
  /// [GlassColorsInternal.lumaOf], clear glass by [_clearGlassWhite], regular
  /// glass by [spotGain].
  ///
  /// Tinted and clear values are not checked on a device.
  static double spotGainFor(
    Brightness brightness, {
    Color? tint,
    bool clear = false,
  }) {
    if (tint != null) {
      final luma = GlassColorsInternal.lumaOf(tint);
      final t = math.pow(luma.clamp(0.0, 1.0), _tintLuminanceExponent);
      return _spotGainOfWhite(
        _tintWhiteFrom + (_tintWhiteTo - _tintWhiteFrom) * t,
      );
    }
    if (clear) return _spotGainOfWhite(_clearGlassWhite);
    return spotGain(brightness);
  }
}
