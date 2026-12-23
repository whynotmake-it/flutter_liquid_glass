import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2.2,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Drag(
      1.4,
      2.1,
      find.byType(Navigator),
      at: const Alignment(0.1, 0.5),
      by: const Offset(0, -170),
      lift: 0.05,
      curve: Curves.easeIn,
    ),
    Tap(4.1, find.byType(Navigator), at: const Alignment(-0.85, 0.7)),
  ],
);
