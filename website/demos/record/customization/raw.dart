import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.9,
  steps: [
    Tap(0.5, find.byType(RawGlassSelector)),
    Drag(
      1.7,
      3,
      find.byType(RawGlassSelector),
      by: const Offset(100, 0),
      lift: 0.4,
    ),
    Tap(
      4.2,
      find.byType(RawGlassSelector),
      at: const Alignment(-0.66, 0),
    ),
  ],
);
