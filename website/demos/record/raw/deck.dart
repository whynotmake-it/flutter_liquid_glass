import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_deck.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 0.9,
  fade: 0.4,
  steps: [
    Drag(
      0.4,
      1.4,
      find.byType(Fader).at(1),
      at: const Alignment(0.1, 0),
      by: const Offset(0, -46),
    ),
    Drag(1.6, 2.4, find.byType(Knob), by: const Offset(26, 0)),
    Tap(2.6, find.byType(Pad).at(2)),
    Tap(2.9, find.byType(Pad).at(5)),
    Drag(
      3.3,
      4.5,
      find.byType(DeckKeys),
      at: const Alignment(-0.25, 0),
      by: const Offset(172, 0),
    ),
    Drag(4.7, 5.2, find.byType(RawGlassWheel), by: const Offset(0, -68)),
  ],
);
