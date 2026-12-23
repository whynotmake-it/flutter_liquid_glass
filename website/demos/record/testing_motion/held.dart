import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 3.1,
  steps: [
    Tap(0.5, find.text('Basil')),
    Drag(
      1.9,
      4,
      find.byType(GlassPageScaffold).last,
      by: const Offset(215, 0),
      at: const Alignment(-0.98, 0.2),
      lift: 0.1,
      curve: const Interval(0, 0.4, curve: Curves.easeInOutSine),
    ),
  ],
);
