import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _strip = find.byType(RawGlassSlider);

final script = Script(
  seconds: 8,
  still: 4.2,
  steps: [
    Drag(
      0.5,
      2.8,
      _strip,
      at: const Alignment(-0.12, 0),
      by: const Offset(150, 0),
      lift: 0.3,
    ),
    Drag(
      3.5,
      4.5,
      find.byType(CustomScrollView),
      by: const Offset(0, -330),
      at: const Alignment(0, 0.6),
    ),
    Drag(
      5,
      5.9,
      find.byType(CustomScrollView),
      by: const Offset(0, 420),
      at: const Alignment(0, -0.4),
    ),
    Drag(
      6.3,
      7.4,
      _strip,
      at: const Alignment(0.72, 0),
      by: const Offset(-150, 0),
      lift: 0.2,
    ),
  ],
);
