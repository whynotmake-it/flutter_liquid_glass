import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.6,
  steps: [
    Drag(
      0.5,
      2.2,
      find.text('Shuffle'),
      by: const Offset(-46, 26),
      lift: 0.5,
    ),
    Tap(3.4, find.text('Pause')),
  ],
);
