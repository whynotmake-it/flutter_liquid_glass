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
      1.8,
      find.byType(RawGlassWheel),
      by: const Offset(0, -130),
      at: const Alignment(0.3, 0.5),
    ),
    Drag(
      2.7,
      4,
      find.byType(RawGlassWheel),
      by: const Offset(0, 130),
      at: const Alignment(0.3, -0.5),
    ),
  ],
);
