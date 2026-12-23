import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 2.3,
  steps: [
    Drag(
      0.5,
      3,
      find.byType(GlassSegmentedControl<String>),
      by: const Offset(194, 0),
      at: const Alignment(-0.571, 0),
      lift: 0.3,
      curve: const Interval(0, 0.75, curve: Curves.easeInOut),
    ),
    Tap(
      4.1,
      find.byType(GlassSegmentedControl<String>),
      at: const Alignment(-0.571, 0),
    ),
  ],
);
