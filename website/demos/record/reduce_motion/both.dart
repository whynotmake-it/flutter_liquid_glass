import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 1.72,
  steps: [
    Tap(0.5, find.byType(GestureDetector)),
    Tap(1.5, find.byType(GestureDetector)),
    Tap(2.7, find.byType(GestureDetector)),
    Tap(2.95, find.byType(GestureDetector)),
  ],
);
