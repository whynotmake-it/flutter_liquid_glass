import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.9,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Tap(1.4, find.text('Cycling')),
    Tap(2.1, find.text('All layers')),
    Tap(2.9, find.text('Cycling')),
    Tap(3.6, find.text('Transit')),
    Tap(4.4, find.byType(Navigator), at: const Alignment(-0.85, 0.7)),
  ],
);
