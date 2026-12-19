import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// One way a glass shape moves what is drawn over it away from its rim:
/// by [amount] at the rim, falling along a quarter circle to nothing
/// [depth] deep, as a lifted iOS lens does with what it selects.
@immutable
final class LiquidGlassContentBend {
  /// A bend of [amount] at the rim that reaches [depth] deep, both in
  /// logical pixels.
  const LiquidGlassContentBend({required this.amount, required this.depth});

  /// How far from its place the rim shows the content, in logical pixels.
  final double amount;

  /// How deep from the rim the bend reaches, in logical pixels.
  final double depth;

  /// How deep from the rim lies what shows [at] from it.
  double shownDepth(double at) {
    if (at < 0 || at >= depth) return at;
    final x = 1 - at / depth;
    return at + amount * (1 - math.sqrt(1 - x * x));
  }

  /// How deep from the rim lies what shows [at] from it through [bends],
  /// applied in order from the one nearest the eye.
  static double shownDepthThrough(
    Iterable<LiquidGlassContentBend> bends,
    double at,
  ) {
    var shown = at;
    for (final bend in bends) {
      shown = bend.shownDepth(shown);
    }
    return shown;
  }

  @override
  bool operator ==(Object other) =>
      other is LiquidGlassContentBend &&
      other.amount == amount &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(amount, depth);

  @override
  String toString() => 'LiquidGlassContentBend(amount: $amount, depth: $depth)';
}
