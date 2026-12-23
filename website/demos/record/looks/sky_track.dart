import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 0.1,
  steps: [
    Drag(
      0.4,
      2.2,
      find.byType(GlassSwitch),
      by: const Offset(30, 0),
      at: const Alignment(-0.5, 0),
      lift: 0.5,
    ),
    Tap(3.3, find.byType(GlassSwitch)),
  ],
);
