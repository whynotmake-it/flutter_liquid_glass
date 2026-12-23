import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/listening.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.6,
  fade: 0.3,
  steps: [
    Drag(
      0.5,
      2.3,
      find.byType(Level),
      at: const Alignment(-0.38, 0),
      by: const Offset(330, 0),
    ),
    Drag(
      2.8,
      4.2,
      find.byType(Level),
      at: const Alignment(0.55, 0),
      by: const Offset(-330, 0),
    ),
  ],
);
