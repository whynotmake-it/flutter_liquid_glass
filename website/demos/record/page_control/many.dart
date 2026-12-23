import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.7,
  steps: [
    Drag(
      0.5,
      2.3,
      find.byType(GlassPageControl),
      by: const Offset(126, 0),
      at: const Alignment(-0.74, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
    Drag(
      2.9,
      4.6,
      find.byType(GlassPageControl),
      by: const Offset(-150, 0),
      at: const Alignment(0.74, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
  ],
);
