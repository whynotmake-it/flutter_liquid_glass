import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.4,
  steps: [
    Drag(
      0.4,
      1.7,
      find.byType(GlassSlider),
      by: const Offset(76, 0),
      lift: 0.25,
    ),
    Drag(
      2.2,
      4.6,
      find.byType(GlassSlider),
      by: const Offset(-85, 0),
      at: const Alignment(0.41, 0),
      lift: 0.2,
    ),
  ],
);
