import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 3.1,
  steps: [
    Tap(0.6, find.byType(GlassZoomSource).at(1)),
    Drag(
      2.1,
      3.9,
      find.byType(GlassPageScaffold).last,
      by: const Offset(60, 300),
      at: const Alignment(0, -0.35),
      curve: Curves.easeInOutSine,
    ),
  ],
);
