import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2.6,
  steps: [
    Tap(0.5, find.byType(InputRegion).last, at: const Alignment(-1.35, -1.35)),
    Drag(
      1.5,
      3,
      find.byType(InputRegion).last,
      by: const Offset(44, -20),
      lift: 0.3,
      curve: const Interval(0, 0.6, curve: Curves.easeInOut),
    ),
    Drag(
      3.6,
      4.8,
      find.byType(InputRegion).last,
      by: const Offset(72, 10),
      lift: 0.2,
      curve: const Interval(0, 0.7, curve: Curves.easeInOut),
    ),
  ],
);
