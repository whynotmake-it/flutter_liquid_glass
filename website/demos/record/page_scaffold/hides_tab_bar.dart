import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 2.2,
  steps: [
    Tap(0.6, find.byType(GridView), at: const Alignment(-0.5, -0.4)),
    Drag(
      2.8,
      4.2,
      find.byType(GlassTabScaffold),
      by: const Offset(320, 0),
      at: const Alignment(-0.985, 0.1),
      lift: 0.1,
    ),
  ],
);
