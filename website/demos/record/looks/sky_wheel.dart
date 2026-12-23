import 'package:apple_liquid_glass_example/looks/sky_wheel.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.8,
  still: 0.1,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.8,
      find.byType(SkyWheel),
      by: const Offset(0, -108),
      at: const Alignment(0, 0.5),
      lift: 0.1,
    ),
    Drag(
      2.8,
      4.2,
      find.byType(SkyWheel),
      by: const Offset(0, 108),
      at: const Alignment(0, -0.5),
      lift: 0.1,
    ),
  ],
);
