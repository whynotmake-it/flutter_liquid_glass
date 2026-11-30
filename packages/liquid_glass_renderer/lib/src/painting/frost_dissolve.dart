import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:meta/meta.dart';

/// The rows between which a frost dissolves into what lies under it: whole
/// at [whole], gone at [gone], smoothly between them.
@internal
@immutable
final class FrostDissolve {
  /// Creates the rows.
  const FrostDissolve(this.whole, this.gone);

  /// The rows of a frost that is whole everywhere.
  static const none = FrostDissolve(-99999, -100000);

  /// The row where the frost is whole.
  final double whole;

  /// The row where the frost is gone.
  final double gone;

  /// Whether the frost is whole everywhere.
  bool get isNone => whole == none.whole && gone == none.gone;

  /// The rows moved by [offset] and then scaled by [factor].
  FrostDissolve mapped(double offset, double factor) => isNone
      ? this
      : FrostDissolve((whole + offset) * factor, (gone + offset) * factor);

  /// How much of the frost shows at [row].
  double at(double row) {
    final t = ((row - gone) / (whole - gone)).clamp(0.0, 1.0);
    final (cubic, quartic, quintic) = frostEase;
    return t * t * t * (t * (t * quintic + quartic) + cubic);
  }

  @override
  bool operator ==(Object other) =>
      other is FrostDissolve && other.whole == whole && other.gone == gone;

  @override
  int get hashCode => Object.hash(whole, gone);
}

/// Where the frost of [band], drawn over [clip], dissolves into what lies
/// under it, in the rows of [clip]'s coordinates.
@internal
FrostDissolve frostDissolveOf(LiquidGlassFrostBand band, Rect clip) =>
    switch (band.fadeRows(clip)) {
      (:final whole, :final gone) => FrostDissolve(whole, gone),
      null => FrostDissolve.none,
    };

/// Erases what the layer [canvas] draws into holds over [rect] as far as
/// [dissolve], in the canvas's rows, says the frost is gone there: what
/// `backdrop_frost.frag` does to a frost it draws, for a frost Impeller
/// drew.
@internal
void paintFrostDissolve(Canvas canvas, Rect rect, FrostDissolve dissolve) {
  // A gradient is straight between its stops: enough of them that no change
  // of slope shows as a line.
  const steps = 32;
  canvas.drawRect(
    rect,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..isAntiAlias = false
      ..shader = ui.Gradient.linear(
        Offset(0, dissolve.gone),
        Offset(0, dissolve.whole),
        [
          for (var i = 0; i <= steps; i++)
            Color.fromRGBO(
              0,
              0,
              0,
              dissolve.at(
                dissolve.gone + (dissolve.whole - dissolve.gone) * i / steps,
              ),
            ),
        ],
        [for (var i = 0; i <= steps; i++) i / steps],
      ),
  );
}
