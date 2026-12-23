import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/layers/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 2.2,
  steps: [
    Drag(
      0.4,
      2.4,
      find.byType(Viewer),
      at: const Alignment(0.35, 0.35),
      by: const Offset(-280, -160),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      3,
      5,
      find.byType(Viewer),
      at: const Alignment(-0.4, -0.35),
      by: const Offset(290, 170),
      curve: Curves.easeInOutCubic,
    ),
  ],
);
