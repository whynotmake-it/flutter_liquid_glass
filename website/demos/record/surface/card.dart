import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      2,
      find.byType(GlassSurface),
      at: const Alignment(0.22, 0),
      by: const Offset(70, 26),
    ),
    Tap(3, find.byType(Icon)),
    Tap(4.1, find.byType(Icon)),
  ],
);
