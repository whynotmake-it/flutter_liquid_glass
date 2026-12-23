import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_deck.dart';
import 'package:glass_docs_demos/demos/raw/_ink.dart';
import 'package:glass_docs_demos/demos/raw/_transit.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 8,
  still: 1.3,
  steps: [
    Drag(
      0.5,
      1.7,
      find.byType(PencilSlider),
      by: const Offset(84, 0),
    ),
    Drag(
      2.2,
      3.2,
      find.byType(TransitSelector),
      at: const Alignment(-0.66, 0),
      by: const Offset(178, 0),
    ),
    Tap(3.6, find.byType(ToggleLever)),
    Tap(4.1, find.byType(TransitStepper), at: const Alignment(0.5, 0)),
    Tap(4.6, find.byType(TallyStepper), at: const Alignment(0.35, 0)),
    Tap(5, find.byType(ScribbleSwitch)),
    Drag(
      5.4,
      6.4,
      find.byType(DeckKeys),
      at: const Alignment(0.66, -0.2),
      by: const Offset(-178, 0),
    ),
    Drag(
      6.5,
      7.3,
      find.byType(TransitSlider),
      at: const Alignment(0.5, 0),
      by: const Offset(-84, 0),
    ),
  ],
);
