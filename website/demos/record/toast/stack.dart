import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2.6,
  steps: [
    for (final at in const [0.4, 0.9, 1.4, 1.9])
      Tap(at, find.widgetWithText(GlassButton, 'Next step')),
    Drag(
      3,
      3.3,
      find.text('At your door'),
      by: const Offset(0, -70),
      lift: 0.05,
    ),
    Drag(3.7, 4, find.text('On its way'), by: const Offset(0, -70), lift: 0.05),
    Drag(4.4, 4.7, find.text('Packed'), by: const Offset(0, -70), lift: 0.05),
  ],
);
