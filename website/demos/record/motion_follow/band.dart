import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 1.9,
  steps: [
    Drag(
      0.5,
      2.2,
      find.byType(InputRegion).last,
      by: const Offset(210, 0),
      curve: const Interval(0, 0.8, curve: Curves.easeInOut),
    ),
    Drag(
      2.9,
      4.4,
      find.byType(InputRegion).last,
      by: const Offset(-210, 0),
      curve: const Interval(0, 0.8, curve: Curves.easeInOut),
    ),
  ],
);
