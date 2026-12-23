import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 1.3,
  steps: [
    Drag(
      0.4,
      1.9,
      find.byType(GlassSlider),
      by: const Offset(-95, 0),
      lift: 0.3,
    ),
    Drag(
      2.5,
      3.7,
      find.byType(GlassSlider),
      by: const Offset(95, 0),
      at: const Alignment(-0.56, 0),
      lift: 0.2,
    ),
  ],
);
