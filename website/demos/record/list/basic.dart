import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.75,
  steps: [
    Drag(
      0.5,
      1.6,
      find.text('Stove'),
      by: const Offset(0, -330),
      lift: 0.05,
    ),
    Tap(2.3, find.byType(GlassSwitch)),
    Tap(3.3, find.text('Charge the car')),
    Drag(
      4.1,
      5.1,
      find.text('Roof'),
      by: const Offset(0, 340),
      lift: 0.05,
    ),
  ],
);
