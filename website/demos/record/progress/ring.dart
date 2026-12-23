import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0.2,
  steps: [
    for (final at in [0.5, 1.1, 1.7])
      Tap(at, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    for (final at in [2.6, 3.0, 3.4])
      Tap(at, find.byType(GlassStepper), at: const Alignment(-0.5, 0)),
  ],
);
