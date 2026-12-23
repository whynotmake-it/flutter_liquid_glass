import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.9,
  fade: 0.3,
  steps: [
    Drag(
      0.5,
      4,
      find.byType(GlassSlider),
      at: const Alignment(0.45, 0),
      by: const Offset(-140, 0),
      curve: const _ThereAndBack(),
    ),
  ],
);

class const _ThereAndBack() extends Curve {
  @override
  double transform(double t) =>
      Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
}
