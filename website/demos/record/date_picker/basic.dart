import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7,
  still: 1.5,
  fade: 0.4,
  steps: [
    Tap(0.5, find.textContaining('Jul 10')),
    Tap(1.8, find.text('17')),
    Tap(2.7, find.textContaining('AM')),
    Drag(
      3.7,
      4.6,
      find.byType(RawGlassWheel).at(1),
      by: const Offset(0, -138),
      at: const Alignment(0, 0.5),
    ),
    Tap(5.6, find.byType(GlassListSection), at: const Alignment(0.97, 0)),
  ],
);
