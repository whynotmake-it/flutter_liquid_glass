import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.2,
  steps: [
    Drag(
      0.5,
      1.7,
      find.byType(ListView),
      at: const Alignment(0.6, 0.2),
      by: const Offset(-460, 0),
      lift: 0.1,
    ),
    Drag(
      2.5,
      3.8,
      find.byType(ListView),
      at: const Alignment(-0.6, 0.2),
      by: const Offset(500, 0),
      lift: 0.1,
      curve: Curves.easeOut,
    ),
  ],
);
