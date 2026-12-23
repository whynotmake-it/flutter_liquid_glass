import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_color/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2.8,
  steps: [
    Drag(
      0.4,
      1.5,
      find.byType(Paints),
      at: const Alignment(-0.363, 0),
      by: const Offset(50, 22),
    ),
    Drag(
      1.7,
      2.8,
      find.byType(Paints),
      at: const Alignment(0.363, 0),
      by: const Offset(-50, -22),
    ),
    Drag(
      3.1,
      4.1,
      find.byType(Paints),
      at: const Alignment(-0.2316, 0.1294),
      by: const Offset(-50, -22),
    ),
    Drag(
      4.3,
      5.3,
      find.byType(Paints),
      at: const Alignment(0.2316, -0.1294),
      by: const Offset(50, 22),
    ),
  ],
);
