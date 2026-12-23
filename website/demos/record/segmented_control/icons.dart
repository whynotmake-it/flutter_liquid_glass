import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';
import 'package:glass_docs_demos/stage.dart' show Photo;

final script = Script(
  seconds: 5,
  still: 1.2,
  steps: [
    Drag(
      0.5,
      1.8,
      find.byType(GlassSegmentedControl<Photo>),
      by: const Offset(70, 0),
      at: const Alignment(-0.67, 0),
      lift: 0.3,
    ),
    Tap(
      2.6,
      find.byType(GlassSegmentedControl<Photo>),
      at: const Alignment(0.67, 0),
    ),
    Tap(
      3.8,
      find.byType(GlassSegmentedControl<Photo>),
      at: const Alignment(-0.67, 0),
    ),
  ],
);
