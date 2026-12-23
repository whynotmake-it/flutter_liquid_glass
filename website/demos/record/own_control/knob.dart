import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/knob.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.8,
  steps: [
    Drag(
      0.5,
      2.1,
      find.byType(VolumeKnob),
      by: const Offset(104, 30),
      at: const Alignment(-0.5, -0.45),
      lift: 0.2,
    ),
    Drag(
      2.9,
      4.3,
      find.byType(VolumeKnob),
      by: const Offset(-104, -30),
      at: const Alignment(0.65, -0.12),
      lift: 0.2,
    ),
  ],
);
