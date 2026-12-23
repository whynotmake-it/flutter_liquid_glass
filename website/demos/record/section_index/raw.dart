import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_there_and_back.dart';

final script = Script(
  seconds: 4.4,
  still: 2,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      3.6,
      find.byType(RawGlassSectionIndex),
      at: const Alignment(0.88, -0.44),
      by: const Offset(0, 176),
      lift: 0.3,
      curve: const ThereAndBack(),
    ),
  ],
);
