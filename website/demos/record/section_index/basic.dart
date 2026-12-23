import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_there_and_back.dart';

final script = Script(
  seconds: 5.4,
  still: 2.6,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      4.6,
      find.byType(GlassSectionIndex),
      at: const Alignment(0.96, -0.42),
      by: const Offset(0, 300),
      lift: 0.3,
      curve: const ThereAndBack(),
    ),
  ],
);
