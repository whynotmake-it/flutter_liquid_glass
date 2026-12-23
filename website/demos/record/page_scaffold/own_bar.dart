import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  fade: 0.3,
  still: 2.2,
  steps: [
    Drag(
      0.5,
      2.2,
      find.byType(ListView),
      by: const Offset(0, -330),
      at: const Alignment(0.4, 0.45),
      lift: 0.1,
    ),
    Drag(
      2.9,
      4.3,
      find.byType(ListView),
      by: const Offset(0, 350),
      at: const Alignment(0.4, -0.45),
      lift: 0.1,
    ),
  ],
);
