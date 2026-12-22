import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';

/// The mask of a scroll edge's frost by row: whole at [whole], down to
/// [floor] at [gone], smoothly between them. Where shader filters run, the
/// mask narrows the frost's blur by [taper], drawn from levels of its copy
/// or from Impeller's blurs mixed by [blurShareAt], and the frost covers
/// what lies under it whole, but for a band that [fadesOut]; elsewhere the
/// mask is how much of one blur covers what lies under it.
@internal
@immutable
final class FrostDissolve {
  /// Creates the rows.
  const FrostDissolve(
    this.whole,
    this.gone, {
    this.floor = 0,
    this.taper = LiquidGlassFrostTaper.followsMask,
    this.fadesOut = false,
  }) : assert(
         floor >= 0 && floor < 1,
         'A frost keeps less than all of itself.',
       );

  /// The rows of a frost that is whole everywhere.
  static const none = FrostDissolve(-99999, -100000);

  /// The row where the frost is whole.
  final double whole;

  /// The row where the frost is gone, but for its [floor].
  final double gone;

  /// How much of the frost shows at [gone] and past it: 0 for a frost that
  /// is gone there.
  final double floor;

  /// How the frost's blur narrows as the mask falls
  /// ([LiquidGlassFrostBand.taper]).
  final LiquidGlassFrostTaper taper;

  /// Whether the frost gives way to what lies under it where its mask is
  /// nearly gone: a soft band's does, a hard band's covers it to its edge.
  final bool fadesOut;

  /// Whether the frost is whole everywhere.
  bool get isNone => whole == none.whole && gone == none.gone;

  /// Whether these are the rows of [other] moved by [by].
  bool isMoveOf(FrostDissolve other, double by) =>
      floor == other.floor &&
      taper == other.taper &&
      fadesOut == other.fadesOut &&
      (isNone && other.isNone ||
          (whole - other.whole - by).abs() <= moveSlack &&
              (gone - other.gone - by).abs() <= moveSlack);

  /// The rows moved by [by], without what the move rounds off ([steady]).
  FrostDissolve movedBy(double by) => isNone
      ? this
      : FrostDissolve(
          steady(whole + by),
          steady(gone + by),
          floor: floor,
          taper: taper,
          fadesOut: fadesOut,
        );

  /// The rows moved by [offset] and then scaled by [factor].
  FrostDissolve mapped(double offset, double factor) => isNone
      ? this
      : FrostDissolve(
          (whole + offset) * factor,
          (gone + offset) * factor,
          floor: floor,
          taper: taper,
          fadesOut: fadesOut,
        );

  /// How much of the frost shows at [row].
  double at(double row) {
    final t = ((row - gone) / (whole - gone)).clamp(0.0, 1.0);
    final (cubic, quartic, quintic) = frostEase;
    final eased = t * t * t * (t * (t * quintic + quartic) + cubic);
    return floor + (1 - floor) * eased;
  }

  /// [color] dissolving as the frost does: whole at [whole], [floor] of it
  /// at [gone], on its ease.
  ui.Gradient gradient(Color color) => gradientOf(color, (mask) => mask);

  /// [color] at each row by [alpha] of the mask there.
  ui.Gradient gradientOf(Color color, double Function(double mask) alpha) {
    // A gradient is straight between its stops: enough of them that no
    // change of slope shows as a line.
    const steps = 32;
    return ui.Gradient.linear(
      Offset(0, gone),
      Offset(0, whole),
      [
        for (var i = 0; i <= steps; i++)
          color.withValues(
            alpha: color.a * alpha(at(gone + (whole - gone) * i / steps)),
          ),
      ],
      [for (var i = 0; i <= steps; i++) i / steps],
    );
  }

  /// How much of what lies under the frost it covers where its mask is at
  /// [mask]: all of it, but for a frost that [fadesOut], which gives way
  /// below [bandFadeMask].
  double coverAt(double mask) =>
      fadesOut ? (mask / bandFadeMask).clamp(0.0, 1.0) : 1;

  /// The blurs a frost drawn over a backdrop by Impeller mixes as its mask
  /// narrows its blur, as shares of its whole sigma, the finest first and
  /// the whole last: each half the next, as a copy's levels are, at most
  /// [most]. A frost that keeps some of itself starts from its sigma at its
  /// [floor]; one that [fadesOut] from the sharp content.
  List<double> blurStops({int most = 3}) {
    final least = fadesOut ? 0.0 : taper.at(floor);
    final stops = <double>[1];
    while (stops.length < most && stops.first / 2 > least) {
      stops.insert(0, stops.first / 2);
    }
    if (least > 0 && stops.first > least) {
      if (stops.length == most) stops.removeAt(0);
      stops.insert(0, least);
    }
    return stops;
  }

  /// How much of the blur at [stops] `[i]` ([blurStops]) shows over the finer
  /// ones where the mask is at [mask], so that they mix to the variance the
  /// mask asks.
  double blurShareAt(List<double> stops, int i, double mask) {
    if (i == 0 && !fadesOut) return coverAt(mask);
    final asked = taper.at(mask);
    final below = i == 0 ? 0.0 : stops[i - 1];
    final share =
        (asked * asked - below * below) / (stops[i] * stops[i] - below * below);
    return share.clamp(0.0, 1.0) * coverAt(mask);
  }

  @override
  bool operator ==(Object other) =>
      other is FrostDissolve &&
      other.whole == whole &&
      other.gone == gone &&
      other.floor == floor &&
      other.taper == taper &&
      other.fadesOut == fadesOut;

  @override
  int get hashCode => Object.hash(whole, gone, floor, taper, fadesOut);
}

/// Where the frost of [band], drawn over [clip], dissolves into what lies
/// under it, in the rows of [clip]'s coordinates.
@internal
FrostDissolve frostDissolveOf(LiquidGlassFrostBand band, Rect clip) =>
    switch (band.dissolveRows(clip)) {
      (:final whole, :final gone, :final floor) => FrostDissolve(
        whole,
        gone,
        floor: floor,
        taper: band.taper,
        fadesOut: band is LiquidGlassSoftFrostBand,
      ),
      null => FrostDissolve.none,
    };

/// Erases what the layer [canvas] draws into holds over [rect] as far as
/// [dissolve], in the canvas's rows, says the frost is gone there: a frost
/// Impeller drew, shown over the sharp content by its mask.
@internal
void paintFrostDissolve(Canvas canvas, Rect rect, FrostDissolve dissolve) =>
    paintFrostMask(canvas, rect, dissolve, (mask) => mask);

/// Keeps of what the layer [canvas] draws into over [rect], at each of
/// [dissolve]'s rows, [kept] of the mask there.
@internal
void paintFrostMask(
  Canvas canvas,
  Rect rect,
  FrostDissolve dissolve,
  double Function(double mask) kept,
) {
  canvas.drawRect(
    rect,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..isAntiAlias = false
      ..shader = dissolve.gradientOf(const Color(0xFF000000), kept),
  );
}
