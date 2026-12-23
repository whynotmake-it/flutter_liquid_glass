import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_presentations/react.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.9,
  steps: [
    Drag(
      0.5,
      2.6,
      find.byType(HoldToReact),
      by: const Offset(30, -76),
      curve: const Interval(0.3, 0.75, curve: Curves.easeInOut),
    ),
  ],
);
