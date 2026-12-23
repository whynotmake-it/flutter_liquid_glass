import 'package:apple_liquid_glass_example/looks/pulled_drop.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.62,
  steps: [
    Drag(
      0.5,
      2.6,
      find.byType(PulledDrop),
      at: const Alignment(0.18, 0.25),
      by: const Offset(78, -40),
      lift: 0.3,
    ),
  ],
);
