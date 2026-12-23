import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.4,
  still: 0.2,
  steps: [
    Tap(0.5, find.byType(GlassPageControl), at: const Alignment(0.7, 0)),
    Tap(1.1, find.byType(GlassPageControl), at: const Alignment(0.7, 0)),
    Tap(1.9, find.byType(GlassPageControl), at: const Alignment(-0.7, 0)),
    Tap(2.5, find.byType(GlassPageControl), at: const Alignment(-0.7, 0)),
  ],
);
