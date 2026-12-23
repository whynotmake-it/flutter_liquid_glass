import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.2,
  steps: [
    Drag(
      0.5,
      1.9,
      find.byType(GlassPageControl),
      by: const Offset(38, 0),
      at: const Alignment(-0.58, 0),
      lift: 0.5,
      curve: Curves.linear,
    ),
    Drag(
      2.5,
      3.6,
      find.byType(GlassPageControl),
      by: const Offset(-38, 0),
      at: const Alignment(0.2, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
  ],
);
