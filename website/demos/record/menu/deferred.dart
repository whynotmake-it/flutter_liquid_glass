import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 1.4,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Tap(3.9, find.byType(Navigator), at: const Alignment(-0.85, 0.7)),
  ],
);
