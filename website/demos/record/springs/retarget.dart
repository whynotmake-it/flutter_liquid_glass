import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0.2,
  steps: [
    Drag(
      0.5,
      4,
      find.byType(GestureDetector),
      at: const Alignment(-0.6333, -0.1),
      by: const Offset(120, 0),
      curve: const _ThereAndBack(),
    ),
  ],
);

class const _ThereAndBack() extends Curve {
  @override
  double transformInternal(double t) =>
      Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);

  @override
  double transform(double t) => transformInternal(t);
}
