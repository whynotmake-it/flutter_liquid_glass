import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.2,
  steps: [
    Tap(0.5, find.byType(GestureDetector)),
    Tap(1.9, find.byType(GestureDetector)),
    Tap(2.12, find.byType(GestureDetector)),
    Tap(2.5, find.byType(GestureDetector)),
  ],
);
