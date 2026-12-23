import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 2.3,
  steps: [
    Drag(
      0.5,
      4.1,
      find.byType(GlassSlider),
      at: const Alignment(-0.86, 0),
      by: const Offset(225, 0),
      curve: const _ThereAndBack(),
    ),
  ],
);

class const _ThereAndBack() extends Curve {
  @override
  double transform(double t) {
    final there = t < 0.5 ? t * 2 : 2 - t * 2;
    return Curves.easeInOut.transform((there * 1.4).clamp(0, 1));
  }
}
