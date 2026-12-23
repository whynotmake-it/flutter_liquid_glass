import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 2.5,
  steps: [
    Drag(
      0.5,
      1.2,
      find.byType(GlassSwitch),
      by: const Offset(26, 0),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      1.8,
      3.2,
      find.byType(GlassSlider),
      at: const Alignment(-0.36, 0),
      by: const Offset(70, 0),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      3.6,
      4.6,
      find.byType(GlassSlider),
      at: const Alignment(0.13, 0),
      by: const Offset(-70, 0),
      curve: Curves.easeInOutSine,
    ),
    Tap(5, find.byType(GlassSwitch)),
  ],
);
