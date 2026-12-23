import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 0,
  steps: [
    Press(0.5, 0.9, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    Press(2.2, 2.6, find.byType(GlassStepper), at: const Alignment(-0.5, 0)),
  ],
);
