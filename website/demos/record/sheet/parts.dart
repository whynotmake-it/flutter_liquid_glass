import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  before: (tester) => tester.tap(find.text('Water tank')),
  steps: [
    Drag(
      0.5,
      1.6,
      find.byType(Overlay),
      at: const Alignment(0, 0.1),
      by: const Offset(0, -250),
    ),
    Drag(
      2.6,
      3.7,
      find.byType(Overlay),
      at: const Alignment(0, -0.85),
      by: const Offset(0, 240),
    ),
  ],
);
