import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Finder _slot(int i) => find.byType(GestureDetector).at(i);

final script = Script(
  seconds: 5.6,
  still: 0.84,
  steps: [
    Tap(0.5, _slot(0)),
    Tap(1.9, _slot(3)),
    Tap(2.15, _slot(1)),
    Tap(3.7, _slot(2)),
  ],
);
