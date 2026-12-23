import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 2.2,
  steps: [
    Press(0.4, 1.8, find.byType(GlassContextMenu)),
    Tap(2.9, find.byType(Navigator), at: const Alignment(-0.88, 0.6)),
  ],
);
