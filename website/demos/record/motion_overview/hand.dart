import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.5,
  steps: [
    for (final time in [0.5, 1.7, 1.92, 2.12, 2.34, 3.7])
      Tap(time, find.byType(GestureDetector)),
  ],
);
