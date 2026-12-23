import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7,
  steps: [
    Drag(
      0.5,
      1.7,
      find.byType(GlassSlider),
      at: const Alignment(0.2, 0),
      by: const Offset(-90, 0),
    ),
    Tap(2.3, find.text('Glass')),
    Drag(
      3.3,
      4.5,
      find.byType(GlassSlider),
      at: const Alignment(-0.35, 0),
      by: const Offset(90, 0),
    ),
    Tap(5.2, find.text('Ink')),
  ],
);
