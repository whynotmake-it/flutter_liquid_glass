import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  fade: 0.3,
  still: 1.9,
  steps: [
    Drag(
      0.4,
      1.5,
      find.byType(ListView),
      by: const Offset(0, -230),
      at: const Alignment(0.3, 0.45),
      lift: 0.1,
    ),
    Tap(2.2, find.text('Select')),
    Tap(3.5, find.text('Done')),
    Drag(
      4.2,
      5.2,
      find.byType(ListView),
      by: const Offset(0, 260),
      at: const Alignment(0.3, -0.3),
      lift: 0.1,
    ),
  ],
);
