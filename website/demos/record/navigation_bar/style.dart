import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  fade: 0.3,
  still: 0.1,
  steps: [
    Drag(
      0.5,
      1.5,
      find.byType(ListView),
      by: const Offset(0, -130),
      at: const Alignment(0.4, 0.5),
      lift: 0.1,
    ),
    Drag(
      2.5,
      3.5,
      find.byType(ListView),
      by: const Offset(0, 160),
      at: const Alignment(0.4, -0.3),
      lift: 0.1,
    ),
  ],
);
