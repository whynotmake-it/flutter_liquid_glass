import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 3,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Tap(1.4, find.text('Reading')),
    Drag(
      2.4,
      3.6,
      find.byType(GlassSlider),
      at: const Alignment(0.72, 0),
      by: const Offset(-112, 0),
      lift: 0.3,
    ),
    Tap(4.2, find.byType(Navigator), at: const Alignment(-0.85, 0.8)),
  ],
);
