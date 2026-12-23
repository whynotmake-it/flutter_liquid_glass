import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 0.2,
  steps: [
    Drag(
      0.4,
      1.9,
      find.byType(GlassSwitch),
      by: const Offset(-30, 0),
      lift: 0.4,
    ),
    Tap(2.7, find.byType(GlassSwitch)),
  ],
);
