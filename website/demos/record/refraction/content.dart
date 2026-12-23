import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/refraction/content.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.45,
  steps: [
    Drag(
      0.4,
      2.5,
      find.byType(Ranges),
      at: const Alignment(-0.74, 0),
      by: const Offset(504, 0),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      2.9,
      5,
      find.byType(Ranges),
      at: const Alignment(0.74, 0),
      by: const Offset(-504, 0),
      curve: Curves.easeInOutCubic,
    ),
  ],
);
