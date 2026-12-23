import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 2.55,
  steps: [
    Drag(
      0.5,
      2.2,
      find.byType(RawGlassSwitch).at(1),
      by: const Offset(30, 0),
      at: const Alignment(-0.5, 0),
      lift: 0.5,
    ),
    Tap(3.4, find.byType(GlassSwitch)),
  ],
);
