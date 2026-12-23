import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_transit.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.1,
  steps: [
    Drag(
      0.4,
      1.5,
      find.byType(LineMap),
      at: const Alignment(-0.09, 0.7),
      by: const Offset(146, 0),
    ),
    Tap(2, find.byType(TransitStepper), at: const Alignment(0.5, 0)),
    Tap(2.4, find.byType(TransitSwitch)),
    Drag(
      2.8,
      3.8,
      find.byType(TransitSelector),
      at: const Alignment(-0.66, 0),
      by: const Offset(220, 0),
    ),
    Drag(4, 4.5, find.byType(RawGlassWheel), by: const Offset(0, -58)),
    Press(4.9, 5.2, find.byType(TransitButton)),
  ],
  fade: 0.4,
);
