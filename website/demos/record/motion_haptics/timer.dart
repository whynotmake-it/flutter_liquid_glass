import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_haptics/timer.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7.4,
  still: 3.6,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      1.7,
      find.byType(TimerStrip),
      by: const Offset(-122, 0),
      at: const Alignment(0.4, 0),
    ),
    Drag(
      2.1,
      3.7,
      find.byType(TimerStrip),
      by: const Offset(262, 0),
      at: const Alignment(-0.8, 0),
    ),
    Drag(
      4.3,
      5.4,
      find.byType(TimerStrip),
      by: const Offset(-151, 0),
      at: const Alignment(0.5, 0),
    ),
  ],
);
