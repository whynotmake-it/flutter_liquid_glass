import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 0.2,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.3,
      find.byType(RawGlassWheel).at(1),
      by: const Offset(0, -138),
      at: const Alignment(0, 0.5),
    ),
    Drag(
      1.8,
      2.5,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, -200),
      at: const Alignment(0, 0.8),
    ),
    Drag(
      3,
      3.9,
      find.byType(RawGlassWheel).at(1),
      by: const Offset(0, 138),
      at: const Alignment(0, -0.5),
    ),
    Drag(
      3.6,
      4.3,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, 138),
      at: const Alignment(0, -0.5),
    ),
  ],
);
