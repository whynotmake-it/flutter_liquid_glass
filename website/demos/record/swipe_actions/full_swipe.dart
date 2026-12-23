import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 1.4,
  fade: 0.4,
  steps: [
    Drag(
      0.6,
      1.9,
      find.text('Basil'),
      at: const Alignment(5.5, 0),
      by: const Offset(-330, 0),
      lift: 0.1,
    ),
  ],
);
