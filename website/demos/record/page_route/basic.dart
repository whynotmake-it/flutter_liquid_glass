import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 2.9,
  steps: [
    Tap(0.6, find.byType(Image).at(1)),
    Drag(
      2.1,
      3.9,
      find.byType(GlassPageScaffold).last,
      by: const Offset(320, 0),
      at: const Alignment(-0.98, 0.2),
      lift: 0.3,
      curve: Curves.easeInOutSine,
    ),
  ],
);
