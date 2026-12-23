import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 3.1,
  steps: [
    Tap(0.5, find.text('New note')),
    Drag(
      1.5,
      2.3,
      find.byType(Overlay),
      at: const Alignment(0, -0.82),
      by: const Offset(0, 260),
    ),
    Tap(3.8, find.text('Discard')),
  ],
);
