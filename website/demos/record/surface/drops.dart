import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/surface/drops.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.5,
  steps: [
    Drag(
      0.4,
      2.3,
      find.byType(PaintDrops),
      at: const Alignment(-0.633, -0.16),
      by: const Offset(56, 14),
    ),
    Drag(
      3,
      4.8,
      find.byType(PaintDrops),
      at: const Alignment(0.644, -0.22),
      by: const Offset(-58, 12),
    ),
  ],
);
