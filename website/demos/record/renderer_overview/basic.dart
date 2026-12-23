import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_overview/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2,
  steps: [
    Drag(
      0.4,
      2.6,
      find.byType(Postcards),
      at: const Alignment(0.6, -0.5),
      by: const Offset(-420, 0),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      3.1,
      5.3,
      find.byType(Postcards),
      at: const Alignment(-0.5, -0.5),
      by: const Offset(420, 0),
      curve: Curves.easeInOutCubic,
    ),
  ],
);
