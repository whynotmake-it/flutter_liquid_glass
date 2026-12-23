import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7.4,
  still: 3.6,
  steps: [
    Drag(
      0.4,
      1.8,
      find.byType(RawGlassSlider),
      by: const Offset(-200, 0),
      at: const Alignment(0.25, 0.4),
    ),
    Drag(
      2.3,
      4.3,
      find.text('Before'),
      by: const Offset(-96, 130),
      lift: 0.25,
    ),
    Drag(
      4.7,
      5.5,
      find.text('Before'),
      by: const Offset(96, -130),
      lift: 0.1,
    ),
    Drag(
      5.9,
      6.7,
      find.byType(RawGlassSlider),
      by: const Offset(200, 0),
      at: const Alignment(-0.25, 0.4),
      lift: 0.05,
    ),
  ],
);
