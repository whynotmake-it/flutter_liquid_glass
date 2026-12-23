import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.5,
  steps: [
    Drag(
      0.5,
      2.7,
      find.byType(GlassPageControl),
      by: const Offset(76, 0),
      at: const Alignment(-0.71, 0),
      lift: 0.5,
      curve: Curves.linear,
    ),
    Drag(
      3.3,
      5,
      find.byType(GlassPageControl),
      by: const Offset(-76, 0),
      at: const Alignment(0.55, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
  ],
);
