import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart' as rects;
import 'package:meta/meta.dart';

/// How a scroll edge looks on the screen where it lies this frame, which
/// glass over it draws in its own filter.
@immutable
final class BandLook {
  /// Creates the look.
  const BandLook({
    required this.band,
    required this.dissolve,
    required this.shown,
    required this.devicePixelRatio,
  });

  /// The band as the screen sees it: as wide as the scale of its layer
  /// makes it.
  final LiquidGlassFrostBand band;

  /// Where its frost dissolves, in the screen's logical rows.
  final FrostDissolve dissolve;

  /// What it covers on the screen.
  final Rect shown;

  /// The device pixels of its view per logical pixel.
  final double devicePixelRatio;

  /// This look moved on the screen by [by], without what the move rounds off
  /// ([rects.steady]).
  BandLook movedBy(Offset by) => BandLook(
    band: band,
    dissolve: dissolve.movedBy(by.dy),
    shown: rects.steadyRect(shown.shift(by)),
    devicePixelRatio: devicePixelRatio,
  );

  /// Whether this is [other] moved on the screen by [by].
  bool isMoveOf(BandLook other, Offset by) =>
      band == other.band &&
      devicePixelRatio == other.devicePixelRatio &&
      rects.isMoveOf(shown, other.shown, by) &&
      dissolve.isMoveOf(other.dissolve, by.dy);

  @override
  bool operator ==(Object other) =>
      other is BandLook &&
      other.band == band &&
      other.dissolve == dissolve &&
      other.shown == shown &&
      other.devicePixelRatio == devicePixelRatio;

  @override
  int get hashCode => Object.hash(band, dissolve, shown, devicePixelRatio);
}
