import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.2,
  steps: [
    Drag(
      0.5,
      2.3,
      find.byType(RawGlassSelector),
      by: const Offset(218, 0),
      at: const Alignment(-0.75, 0),
      lift: 0.3,
    ),
    Tap(
      3.3,
      find.byType(RawGlassSelector),
      at: const Alignment(-0.75, 0),
    ),
  ],
);
