import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.2,
  steps: [
    Drag(
      0.5,
      2.1,
      find.byType(GlassSegmentedControl<String>),
      by: const Offset(97, 0),
      at: const Alignment(-0.67, 0),
      lift: 0.3,
    ),
    Tap(
      3,
      find.byType(GlassSegmentedControl<String>),
      at: const Alignment(-0.67, 0),
    ),
  ],
);
