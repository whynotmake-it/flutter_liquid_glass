import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _warmth = find.byType(GlassSlider).first;

final script = Script(
  seconds: 4.2,
  still: 1.5,
  steps: [
    Drag(
      0.5,
      1.8,
      _warmth,
      by: const Offset(150, 0),
      at: const Alignment(-0.3, 0),
      lift: 0.3,
    ),
    Drag(
      2.3,
      3.5,
      _warmth,
      by: const Offset(-150, 0),
      at: const Alignment(0.7, 0),
      lift: 0.3,
    ),
  ],
);
