import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.5,
  steps: [
    Drag(
      0.5,
      4.4,
      find.byType(RawGlassSlider),
      at: const Alignment(-0.255, 0),
      by: const Offset(86, 0),
      curve: const _ThereAndBack(),
    ),
  ],
);

/// Stops short of where it began by the slop the slider takes from a drag, so
/// the value ends where it started.
class const _ThereAndBack() extends Curve {
  static const _slop = 0.118;

  @override
  double transformInternal(double t) => t < 0.5
      ? Curves.easeInOut.transform(2 * t)
      : 1 - (1 - _slop) * Curves.easeInOut.transform(2 * t - 1);

  @override
  double transform(double t) => transformInternal(t);
}
