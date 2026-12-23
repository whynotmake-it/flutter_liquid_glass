import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 0.1,
  steps: [
    Drag(
      0.4,
      0.9,
      find.byType(PageView),
      by: const Offset(-150, 0),
      at: const Alignment(0.6, 0.1),
      lift: 0.05,
    ),
    Drag(
      1.6,
      2.1,
      find.byType(PageView),
      by: const Offset(-150, 0),
      at: const Alignment(0.6, 0.1),
      lift: 0.05,
    ),
    Drag(
      2.9,
      4.5,
      find.byType(RawGlassPageControl),
      by: const Offset(-36, 0),
      lift: 0.4,
    ),
  ],
);
