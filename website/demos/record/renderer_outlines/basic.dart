import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_outlines/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.2,
  still: 2,
  steps: [
    Drag(
      0.4,
      2.1,
      find.byType(Pin),
      at: const Alignment(-0.6, -0.2),
      by: const Offset(190, -30),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      2.3,
      4.2,
      find.byType(Pin),
      at: const Alignment(-0.6, -0.2),
      by: const Offset(-350, 50),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      4.4,
      5.6,
      find.byType(Pin),
      at: const Alignment(-0.6, -0.2),
      by: const Offset(160, -20),
      curve: Curves.easeInOutCubic,
    ),
  ],
);
