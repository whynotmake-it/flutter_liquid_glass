import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 2.2,
  steps: [
    Tap(0.5, find.byType(GlassSwitch)),
    Drag(
      1.6,
      3.6,
      find.byType(GlassSwitch),
      by: const Offset(-34, 0),
      at: const Alignment(0.4, 0),
      lift: 0.7,
    ),
  ],
);
