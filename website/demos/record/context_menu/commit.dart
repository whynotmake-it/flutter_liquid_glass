import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.9,
  steps: [
    Press(0.4, 1.5, find.byType(GlassContextMenu).at(1)),
    Tap(2.4, find.byType(GlassContextMenu).at(1)),
    Tap(4.2, find.byType(Navigator), at: const Alignment(-0.82, -0.9)),
  ],
);
