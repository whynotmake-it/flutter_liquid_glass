import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 2,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      1.9,
      find.byType(GlassContentScroll),
      at: const Alignment(0.2, -0.45),
      by: const Offset(0, 330),
      curve: Curves.easeOutCubic,
    ),
  ],
);
