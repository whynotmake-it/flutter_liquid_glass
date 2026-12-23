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
      find.byType(GlassPageView),
      by: const Offset(-460, 0),
      at: const Alignment(0.6, 0.2),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      2.7,
      3.2,
      find.byType(GlassPageView),
      by: const Offset(460, 0),
      at: const Alignment(-0.6, 0.2),
      lift: 0.05,
      curve: Curves.easeIn,
    ),
  ],
);
