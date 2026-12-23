import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 2.2,
  steps: [
    Drag(
      0.4,
      3.1,
      find.text('Dawn'),
      to: find.text('Night'),
      lift: 0.3,
      curve: Curves.linear,
    ),
    Tap(3.9, find.text('Dawn')),
  ],
);
