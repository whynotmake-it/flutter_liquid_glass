import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/touch/pad.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 1.6,
  steps: [
    Drag(
      0.5,
      4.3,
      find.byType(FilterPad),
      at: const Alignment(-0.4, 0.305),
      by: const Offset(150, -70),
      curve: const _ThereAndBack(),
    ),
  ],
);

class const _ThereAndBack() extends Curve {
  @override
  double transform(double t) =>
      Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
}
