import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      2,
      find.byType(GlassSlider).last,
      by: const Offset(-60, 0),
      at: const Alignment(0.48, 0),
      lift: 0.3,
    ),
    Drag(
      2.6,
      4.1,
      find.byType(GlassSlider).last,
      by: const Offset(60, 0),
      at: const Alignment(-0.245, 0),
      lift: 0.3,
    ),
  ],
);
