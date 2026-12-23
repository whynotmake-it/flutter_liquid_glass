import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 1.5,
  steps: [
    Drag(
      0.4,
      1.9,
      find.text('C').at(0),
      by: const Offset(262, 175),
      lift: 0.2,
      curve: Curves.linear,
    ),
    Tap(2.2, find.text('A').at(0)),
    Tap(2.45, find.text('G').at(1)),
    Press(2.75, 3.4, find.text('D').at(0)),
    Press(2.85, 3.4, find.text('D').at(2)),
  ],
);
