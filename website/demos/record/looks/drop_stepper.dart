import 'package:apple_liquid_glass_example/looks/drop_stepper.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.2,
  steps: [
    Press(
      0.4,
      2.1,
      find.byType(DropStepper),
      at: const Alignment(0.7, 0),
    ),
    Press(
      2.9,
      4.6,
      find.byType(DropStepper),
      at: const Alignment(-0.7, 0),
    ),
  ],
);
