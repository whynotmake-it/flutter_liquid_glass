import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.45,
  steps: [
    Drag(
      0.5,
      2.3,
      find.byType(GestureDetector),
      at: const Alignment(-0.75, 0.35),
      by: const Offset(560, -110),
    ),
    Press(
      3.2,
      3.7,
      find.byType(GestureDetector),
      at: const Alignment(-0.1, 0.1),
    ),
  ],
);
