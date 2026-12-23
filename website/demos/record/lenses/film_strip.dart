import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      2.2,
      find.byType(RawGlassSelector),
      at: const Alignment(-0.75, 0),
      by: const Offset(255, 0),
      lift: 0.3,
    ),
    Drag(
      3,
      4.4,
      find.byType(RawGlassSelector),
      at: const Alignment(0.75, 0),
      by: const Offset(-255, 0),
      lift: 0.3,
    ),
  ],
);
