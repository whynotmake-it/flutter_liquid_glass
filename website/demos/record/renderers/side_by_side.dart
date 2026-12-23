import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderers/side_by_side.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 0.2,
  steps: [
    Drag(
      0.5,
      2.6,
      find.byType(SideBySide),
      by: const Offset(-105, 0),
      at: const Alignment(-0.6, 0.05),
      lift: 0.1,
      curve: Curves.easeInOutSine,
    ),
    Drag(
      2.9,
      4.9,
      find.byType(SideBySide),
      by: const Offset(105, 0),
      at: const Alignment(-0.95, 0.05),
      lift: 0.1,
      curve: Curves.easeInOutSine,
    ),
  ],
);
