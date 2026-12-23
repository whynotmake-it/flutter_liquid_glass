import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0.2,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.2,
      find.byType(RawGlassWheel).last,
      by: const Offset(0, -122),
      at: const Alignment(0, 0.6),
    ),
    Drag(
      1.7,
      2.4,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, -66),
      at: const Alignment(0, 0.4),
    ),
    Drag(
      3,
      3.8,
      find.byType(RawGlassWheel).last,
      by: const Offset(0, 122),
      at: const Alignment(0, -0.6),
    ),
    Drag(
      3.4,
      4.1,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, 66),
      at: const Alignment(0, -0.4),
    ),
  ],
);
