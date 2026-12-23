import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.8,
  fade: 0.4,
  steps: [
    Drag(
      0.4,
      1.6,
      find.byType(GlassContentScroll),
      at: const Alignment(0, 0.5),
      by: const Offset(0, -170),
    ),
    Drag(
      2.4,
      3.4,
      find.byType(GlassContentScroll),
      by: const Offset(0, 210),
    ),
  ],
);
