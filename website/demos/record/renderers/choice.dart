import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 0.2,
  steps: [
    Tap(0.6, find.text('Blurred').first),
    Drag(
      1.5,
      2.9,
      find.byType(GlassSlider),
      by: const Offset(60, 0),
      at: const Alignment(-0.09, 0),
      lift: 0.3,
    ),
    Tap(3.2, find.text('Flat').first),
    Drag(
      3.8,
      4.7,
      find.byType(GlassSlider),
      by: const Offset(-60, 0),
      at: const Alignment(0.37, 0),
      lift: 0.2,
    ),
    Tap(4.9, find.text('Liquid').first),
  ],
);
