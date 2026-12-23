import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_gestures/puck.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 1.3,
  steps: [
    Drag(
      0.5,
      1.6,
      find.byType(Puck),
      by: const Offset(-190, 50),
      lift: 0.2,
    ),
    Drag(
      2.6,
      3.3,
      find.byType(Puck),
      by: const Offset(170, -60),
      curve: Curves.easeIn,
    ),
  ],
);
