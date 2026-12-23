import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.9,
  before: (tester) => tester.pump(),
  steps: [
    Drag(
      0.5,
      1.3,
      find.byType(Overlay),
      at: const Alignment(0, 0.86),
      by: const Offset(0, -330),
    ),
    Drag(
      2.4,
      3.2,
      find.text('Near you'),
      by: const Offset(0, -330),
    ),
    Drag(
      4.2,
      5.1,
      find.byType(Overlay),
      at: const Alignment(0, -0.85),
      by: const Offset(0, 650),
    ),
  ],
);
