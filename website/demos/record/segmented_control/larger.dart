import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      2,
      find.byType(GlassSegmentedControl<int>),
      by: const Offset(75, 0),
      at: const Alignment(-0.25, 0),
      lift: 0.3,
    ),
    Tap(
      2.9,
      find.byType(GlassSegmentedControl<int>),
      at: const Alignment(-0.25, 0),
    ),
  ],
);
