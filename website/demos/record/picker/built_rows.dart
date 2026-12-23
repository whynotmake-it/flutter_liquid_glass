import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 0.2,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.4,
      find.byType(RawGlassWheel),
      by: const Offset(0, -74),
      at: const Alignment(0.4, 0.4),
    ),
    Drag(
      2.3,
      3.3,
      find.byType(RawGlassWheel),
      by: const Offset(0, 74),
      at: const Alignment(0.4, -0.4),
    ),
  ],
);
