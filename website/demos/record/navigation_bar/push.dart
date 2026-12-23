import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2,
  steps: [
    Tap(0.6, find.text('Mira')),
    Drag(
      2.6,
      4,
      find.byType(GlassPageScaffold),
      by: const Offset(330, 0),
      at: const Alignment(-0.985, 0.2),
      lift: 0.1,
    ),
  ],
);
