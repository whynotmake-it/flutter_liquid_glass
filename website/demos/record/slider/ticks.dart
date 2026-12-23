import 'package:apple_liquid_glass/raw.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.62,
  steps: [
    Drag(
      0.4,
      2.6,
      find.byType(RawGlassSlider),
      by: const Offset(145, 0),
      at: const Alignment(-0.42, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
    Drag(
      3.3,
      4.5,
      find.byType(RawGlassSlider),
      by: const Offset(-145, 0),
      at: const Alignment(0.43, 0),
      lift: 0.2,
    ),
  ],
);
