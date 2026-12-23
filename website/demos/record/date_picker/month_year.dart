import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.4,
  still: 0.2,
  steps: [
    Drag(
      0.5,
      1.4,
      find.byType(RawGlassWheel).first,
      by: const Offset(0, 106),
      at: const Alignment(0, -0.4),
    ),
  ],
);
