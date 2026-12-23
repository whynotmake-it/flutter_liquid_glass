import 'package:flutter/animation.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7,
  still: 1.7,
  steps: [
    Drag(
      0.5,
      3,
      find.text('Today'),
      to: find.text('Journal'),
      lift: 0.4,
      curve: Curves.easeInOutSine,
    ),
    Drag(
      4,
      5.9,
      find.text('Journal'),
      to: find.text('Today'),
      lift: 0.3,
      curve: Curves.easeInOutSine,
    ),
  ],
);
