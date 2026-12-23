import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.2,
  steps: [
    Drag(
      0.4,
      1.8,
      find.byType(GlassSlider),
      by: const Offset(-100, 0),
      at: const Alignment(0.17, 0),
      lift: 0.3,
    ),
    Drag(
      2.4,
      3.5,
      find.byType(GlassSlider),
      by: const Offset(100, 0),
      at: const Alignment(-0.38, 0),
      lift: 0.2,
    ),
  ],
);
