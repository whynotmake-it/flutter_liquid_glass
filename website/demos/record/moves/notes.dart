import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 2.85,
  fade: 0.4,
  steps: [
    Tap(0.4, find.text('Ideas')),
    Drag(
      1.6,
      2.7,
      find.text('Trip'),
      by: const Offset(-90, 0),
      lift: 0.05,
    ),
    Tap(3.3, find.text('Delete')),
  ],
);
