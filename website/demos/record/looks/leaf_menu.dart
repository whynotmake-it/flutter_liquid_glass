import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 2,
  steps: [
    Drag(
      0.4,
      3.4,
      find.text('Olive tree'),
      by: const Offset(0, 160),
      lift: 1,
      curve: const _DownAndUp(),
    ),
  ],
);

class const _DownAndUp() extends Curve {
  @override
  double transformInternal(double t) => t < 0.6
      ? Curves.easeInOut.transform(t / 0.6)
      : 1 - 0.72 * Curves.easeInOut.transform((t - 0.6) / 0.4);

  @override
  double transform(double t) => transformInternal(t);
}
