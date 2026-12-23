import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_there_and_back.dart';

final script = Script(
  seconds: 3.6,
  still: 1.4,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      2.8,
      find.byType(GlassSectionIndex),
      at: const Alignment(0.96, -0.55),
      by: const Offset(0, 180),
      lift: 0.3,
      curve: const ThereAndBack(),
    ),
  ],
);
