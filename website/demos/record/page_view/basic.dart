import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  steps: [
    Drag(
      0.5,
      1.4,
      find.byType(GlassPageView),
      by: const Offset(-420, 0),
      at: const Alignment(0.6, 0.5),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      2,
      2.4,
      find.byType(GlassPageView),
      by: const Offset(-420, 0),
      at: const Alignment(0.6, 0.5),
      lift: 0.05,
      curve: Curves.easeIn,
    ),
    Tap(
      3.2,
      find.byType(GlassPageControl),
      at: const Alignment(-0.8, 0),
    ),
    Tap(
      4.1,
      find.byType(GlassPageControl),
      at: const Alignment(-0.8, 0),
    ),
  ],
);
