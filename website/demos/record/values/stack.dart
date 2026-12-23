import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Drag _throw(double start, double dx, double dy) => Drag(
  start,
  start + 0.42,
  find.byType(InputRegion).last,
  at: const Alignment(0, 0.2),
  by: Offset(dx, dy),
  lift: 0.1,
  curve: Curves.easeIn,
);

final script = Script(
  seconds: 6,
  still: 0.86,
  steps: [
    _throw(0.5, 150, -14),
    _throw(1.75, -150, 10),
    _throw(3, 140, 20),
    _throw(4.25, -140, -16),
  ],
);
