import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.2,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.4,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, -74),
      at: const Alignment(0, 0.3),
    ),
    Drag(
      2,
      2.7,
      find.byType(RawGlassWheel).at(1),
      by: const Offset(0, -106),
      at: const Alignment(0, 0.4),
    ),
    Drag(
      3.1,
      3.9,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, 74),
      at: const Alignment(0, -0.3),
    ),
    Drag(
      3.5,
      4.2,
      find.byType(RawGlassWheel).at(1),
      by: const Offset(0, 106),
      at: const Alignment(0, -0.4),
    ),
  ],
);
