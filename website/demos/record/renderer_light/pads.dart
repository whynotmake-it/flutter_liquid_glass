import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_light/pads.dart';
import 'package:glass_docs_demos/script.dart';

Finder _pad(String name) => find.widgetWithText(DrumPad, name);

final script = Script(
  seconds: 5,
  still: 2.5,
  steps: [
    Drag(
      0.4,
      1.8,
      _pad('Kick'),
      at: const Alignment(-0.6, 0.5),
      by: const Offset(80, -70),
    ),
    Drag(
      1.6,
      3,
      _pad('Hat'),
      at: const Alignment(-0.5, -0.5),
      by: const Offset(70, 60),
    ),
    Press(2.1, 3, _pad('Snare'), at: const Alignment(0.3, 0.3)),
    Tap(3.5, _pad('Clap')),
  ],
);
