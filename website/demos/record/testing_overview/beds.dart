import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 4.3,
  fade: 0.5,
  steps: [
    Tap(0.6, find.byType(GlassSwitch).at(1)),
    Drag(
      1.7,
      2.4,
      find.text('Mint'),
      by: const Offset(-110, 0),
      at: const Alignment(3, 0),
      lift: 0.05,
    ),
    Tap(3.1, find.text('Remove')),
    Tap(4.7, find.text('Remove').last),
  ],
);
