import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0,
  steps: [
    Tap(0.5, find.byType(GlassStepper).first, at: const Alignment(0.5, 0)),
    Tap(1.3, find.byType(GlassStepper).last, at: const Alignment(0.5, 0)),
    Tap(2.6, find.byType(GlassStepper).first, at: const Alignment(-0.5, 0)),
    Tap(3.6, find.byType(GlassStepper).last, at: const Alignment(-0.5, 0)),
  ],
);
