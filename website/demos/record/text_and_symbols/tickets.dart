import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 0.78,
  steps: [
    for (final time in [0.5, 1.0, 1.25, 1.5])
      Tap(time, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    for (final time in [3.0, 3.25, 3.5, 3.75])
      Tap(time, find.byType(GlassStepper), at: const Alignment(-0.5, 0)),
  ],
);
