import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 2.4,
  fade: 0.3,
  steps: [
    Tap(0.5, find.text('Playback')),
    Drag(
      1.9,
      2.6,
      find.byType(GlassSwitch),
      by: const Offset(26, 0),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      3,
      4,
      find.byType(GlassSlider),
      at: const Alignment(-0.2, 0),
      by: const Offset(80, 0),
      curve: Curves.easeInOutSine,
    ),
    Drag(
      4.7,
      5.2,
      find.byType(GlassPageScaffold),
      at: const Alignment(-0.98, 0.3),
      by: const Offset(320, 0),
      curve: Curves.easeIn,
    ),
  ],
);
