import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

class const _ByWay(final double rest) extends Curve {
  @override
  double transformInternal(double t) => switch (t) {
    < 0.25 => rest * Curves.easeInOut.transform(t / 0.25),
    < 0.68 => rest,
    _ => rest + (1 - rest) * Curves.easeInOut.transform((t - 0.68) / 0.32),
  };
}

final script = Script(
  seconds: 4.4,
  still: 2.9,
  fade: 0.4,
  steps: [
    Drag(
      0.4,
      3.6,
      find.byType(GlassButton),
      by: const Offset(10, 158),
      lift: 0.7,
      curve: const _ByWay(0.4),
    ),
  ],
);
