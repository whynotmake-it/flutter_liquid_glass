import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.5,
  steps: [
    Drag(
      0.5,
      2,
      find.byType(GlassSlider).first,
      by: const Offset(120, 0),
      at: const Alignment(-0.3, 0),
      lift: 0.3,
    ),
    Drag(
      2.8,
      4.1,
      find.byType(GlassSlider).first,
      by: const Offset(-120, 0),
      at: const Alignment(0.4, 0),
      lift: 0.2,
    ),
  ],
);
