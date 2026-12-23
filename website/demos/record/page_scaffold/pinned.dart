import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.2,
  fade: 0.3,
  still: 2.6,
  steps: [
    Drag(
      0.5,
      2.4,
      find.byType(CustomScrollView),
      by: const Offset(0, -300),
      at: const Alignment(0.5, 0.75),
      lift: 0.1,
    ),
    Drag(
      3.2,
      5,
      find.byType(CustomScrollView),
      by: const Offset(0, 330),
      at: const Alignment(0.5, -0.4),
      lift: 0.1,
    ),
  ],
);
