import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_composer/trips.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.4,
  steps: [
    Drag(
      0.4,
      2.2,
      find.byType(PhotoList),
      at: const Alignment(0, 0.6),
      by: const Offset(0, -300),
    ),
    Drag(
      2.7,
      4.5,
      find.byType(PhotoList),
      at: const Alignment(0, -0.6),
      by: const Offset(0, 310),
    ),
  ],
);
