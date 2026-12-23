import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_performance/ground.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.2,
  steps: [
    Drag(
      0.4,
      1.8,
      find.byType(PhotoPager),
      at: const Alignment(0.7, -0.2),
      by: const Offset(-300, 0),
    ),
    Drag(
      2.7,
      4.1,
      find.byType(PhotoPager),
      at: const Alignment(-0.7, -0.2),
      by: const Offset(300, 0),
    ),
  ],
);
