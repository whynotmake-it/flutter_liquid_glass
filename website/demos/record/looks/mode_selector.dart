import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 0.1,
  steps: [
    Tap(0.4, find.text('Turbo')),
    Tap(1.6, find.text('Eco')),
    Drag(
      2.7,
      4.1,
      find.text('Eco'),
      to: find.text('Sport'),
      lift: 0.3,
      curve: Curves.linear,
    ),
    Tap(4.6, find.text('Eco')),
  ],
);
