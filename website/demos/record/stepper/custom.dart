import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 0,
  steps: [
    Tap(0.5, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    Tap(1.5, find.byType(GlassStepper), at: const Alignment(-0.5, 0)),
    Tap(2.4, find.byType(GlassStepper), at: const Alignment(-0.5, 0)),
    Tap(3.4, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
  ],
);
