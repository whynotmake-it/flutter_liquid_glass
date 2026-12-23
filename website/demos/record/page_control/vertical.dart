import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.6,
  steps: [
    Tap(
      0.5,
      find.byType(GlassPageControl),
      at: const Alignment(0, 0.8),
    ),
    Drag(
      1.6,
      3.4,
      find.byType(GlassPageControl),
      by: const Offset(0, -20),
      lift: 0.5,
      curve: Curves.linear,
    ),
  ],
);
