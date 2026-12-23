import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  before: (tester) => tester.tap(find.text('Teas')),
  steps: [
    Drag(
      0.5,
      1.3,
      find.byType(Overlay),
      at: const Alignment(0, 0.1),
      by: const Offset(0, -260),
    ),
    Drag(
      2.6,
      3.4,
      find.byType(Overlay),
      at: const Alignment(0, -0.85),
      by: const Offset(0, 240),
    ),
  ],
);
