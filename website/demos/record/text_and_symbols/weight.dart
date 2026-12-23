import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 1.5,
  steps: [
    for (final time in [0.5, 1.9, 3.3]) Tap(time, find.byType(GestureDetector)),
  ],
);
