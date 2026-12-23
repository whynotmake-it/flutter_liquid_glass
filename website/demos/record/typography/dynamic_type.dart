import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 3.2,
  steps: [
    Drag(
      0.5,
      2.8,
      find.byType(GlassSlider),
      by: const Offset(430, 0),
      at: const Alignment(-0.425, 0),
      lift: 0.3,
    ),
    Drag(
      3.3,
      5.2,
      find.byType(GlassSlider),
      by: const Offset(-430, 0),
      at: const Alignment(0.93, 0),
      lift: 0.3,
    ),
  ],
);
