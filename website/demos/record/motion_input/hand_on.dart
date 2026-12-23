import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2.3,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      3.2,
      find.byType(InputRegion).last,
      by: const Offset(98, -66),
      lift: 0.8,
      curve: const Interval(0, 0.9, curve: Curves.easeInOutCubic),
    ),
  ],
);
