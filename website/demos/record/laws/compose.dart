import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.34,
  steps: [
    Drag(
      0.5,
      1.3,
      find.byType(ListView),
      by: const Offset(0, -104),
    ),
    Drag(
      2.8,
      3.5,
      find.byType(ListView),
      by: const Offset(0, 190),
    ),
  ],
);
