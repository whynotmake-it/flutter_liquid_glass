import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  before: (tester) => tester.pump(),
  steps: [
    Drag(0.5, 1.4, find.text('Layers'), by: const Offset(0, -260)),
    Drag(
      2.6,
      3.5,
      find.text('Layers'),
      at: Alignment.topCenter,
      by: const Offset(0, 260),
    ),
  ],
);
