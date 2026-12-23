import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.1,
  before: (tester) => tester.tap(find.text('Up next')),
  steps: [
    Drag(
      0.5,
      2.2,
      find.byType(Overlay),
      at: const Alignment(0, 0.9),
      by: const Offset(0, -640),
    ),
    Drag(
      3.1,
      4.8,
      find.byType(Overlay),
      at: const Alignment(0, -0.74),
      by: const Offset(0, 640),
    ),
  ],
);
