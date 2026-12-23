import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/face.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      1.9,
      find.byType(KnobFace),
      by: const Offset(96, 20),
      at: const Alignment(-0.45, -0.5),
      lift: 0.2,
    ),
    Drag(
      2.4,
      3.8,
      find.byType(KnobFace),
      by: const Offset(-96, -20),
      at: const Alignment(0.62, -0.28),
      lift: 0.2,
    ),
  ],
);
