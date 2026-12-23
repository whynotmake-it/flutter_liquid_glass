import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 2,
  steps: [
    Drag(
      0.5,
      1.3,
      find.text('Snow in April'),
      at: const Alignment(1.6, 0),
      by: const Offset(-300, 0),
      lift: 0.1,
    ),
    Tap(2.8, find.text('Keep')),
  ],
);
