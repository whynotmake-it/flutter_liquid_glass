import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.7,
  steps: [
    Drag(
      0.5,
      1.2,
      find.text('Azores'),
      at: const Alignment(2.6, 0),
      by: const Offset(-190, 0),
    ),
    Drag(
      2.6,
      3.2,
      find.text('Azores'),
      at: const Alignment(2.6, 0),
      by: const Offset(190, 0),
    ),
  ],
);
