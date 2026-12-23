import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 1.8,
  steps: [
    Tap(0.5, find.text('Coast walk')),
    Drag(2, 2.8, find.text('7.4 km, five hours'), by: const Offset(0, -320)),
    Drag(
      4.1,
      5.1,
      find.byType(Overlay),
      at: const Alignment(0, -0.85),
      by: const Offset(0, 640),
    ),
  ],
);
