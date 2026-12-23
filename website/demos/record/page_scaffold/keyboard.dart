import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2,
  steps: [
    Tap(0.6, find.byType(GlassTextField)),
    Drag(
      3,
      3.7,
      find.byType(ListView),
      by: const Offset(0, 170),
      at: const Alignment(0.4, -0.3),
      lift: 0.1,
    ),
  ],
);
