import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.8,
  still: 0.2,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.3,
      find.byType(RawGlassWheel).last,
      by: const Offset(0, -106),
      at: const Alignment(-0.3, 0.4),
    ),
    Drag(
      2.1,
      3,
      find.byType(RawGlassWheel).last,
      by: const Offset(0, 106),
      at: const Alignment(-0.3, -0.4),
    ),
  ],
);
