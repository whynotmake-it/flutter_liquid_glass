import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.3,
  steps: [
    Drag(
      0.4,
      2.2,
      find.byType(ListView),
      at: const Alignment(0.2, 0.7),
      by: const Offset(0, -320),
    ),
    Drag(
      2.7,
      4.5,
      find.byType(ListView),
      at: const Alignment(0.2, -0.5),
      by: const Offset(0, 330),
    ),
  ],
);
