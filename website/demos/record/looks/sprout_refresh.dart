import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 2.2,
  steps: [
    Drag(
      0.5,
      1.7,
      find.text('Cut flowers'),
      by: const Offset(0, 520),
      lift: 0.05,
      curve: Curves.easeOut,
    ),
  ],
);
