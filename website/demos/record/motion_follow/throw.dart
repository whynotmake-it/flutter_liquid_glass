import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.05,
  steps: [
    Drag(
      0.5,
      1,
      find.byType(InputRegion).last,
      by: const Offset(-190, -30),
      curve: Curves.easeIn,
    ),
    Drag(
      2,
      2.5,
      find.byType(InputRegion).last,
      by: const Offset(220, -140),
      curve: Curves.easeIn,
    ),
    Drag(
      3.6,
      4.8,
      find.byType(InputRegion).last,
      by: const Offset(20, 200),
    ),
  ],
);
