import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/lenses/reading_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 1.2,
  steps: [
    Drag(
      0.4,
      4.6,
      find.byType(ReadingGlass),
      at: const Alignment(-0.395, -0.25),
      by: const Offset(300, 110),
      curve: const _ThereAndBack(),
    ),
  ],
);

class const _ThereAndBack() extends Curve {
  @override
  double transform(double t) =>
      Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
}
