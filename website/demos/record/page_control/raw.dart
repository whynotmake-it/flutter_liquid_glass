import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.2,
  steps: [
    Drag(
      0.5,
      2.1,
      find.byType(RawGlassPageControl),
      by: const Offset(72, 0),
      at: const Alignment(-0.25, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
    Drag(
      2.8,
      4.1,
      find.byType(RawGlassPageControl),
      by: const Offset(-72, 0),
      at: const Alignment(0.75, 0),
      lift: 0.3,
      curve: Curves.linear,
    ),
  ],
);
