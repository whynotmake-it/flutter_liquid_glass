import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.1,
  steps: [
    Drag(
      0.5,
      1.7,
      find.byType(ListView),
      at: const Alignment(0.1, 0.6),
      by: const Offset(0, -270),
      lift: 0.1,
    ),
    Drag(
      2.4,
      3.7,
      find.byType(ListView),
      at: const Alignment(0.1, -0.2),
      by: const Offset(0, 390),
      lift: 0.1,
      curve: Curves.easeOut,
    ),
  ],
);
