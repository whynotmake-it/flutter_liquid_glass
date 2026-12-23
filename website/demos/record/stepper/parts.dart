import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 0,
  steps: [
    Tap(0.5, find.byType(GlassStepper), at: const Alignment(0.7, 0)),
    Tap(1.2, find.byType(GlassStepper), at: const Alignment(0.7, 0)),
    Tap(2.2, find.byType(GlassStepper), at: const Alignment(-0.7, 0)),
    Tap(2.9, find.byType(GlassStepper), at: const Alignment(-0.7, 0)),
  ],
);
