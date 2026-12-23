import 'package:apple_liquid_glass/raw.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.45,
  steps: [
    Drag(
      0.5,
      2.2,
      find.byType(RawGlassSlider),
      by: const Offset(110, 0),
      at: const Alignment(-0.25, 0),
      lift: 0.35,
    ),
    Drag(
      2.9,
      4.1,
      find.byType(RawGlassSlider),
      by: const Offset(-110, 0),
      at: const Alignment(0.47, 0),
      lift: 0.2,
    ),
  ],
);
