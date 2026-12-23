import 'package:apple_liquid_glass_example/scenes/lava_page.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 3,
  fade: 0.6,
  steps: [
    Drag(
      1.2,
      4,
      find.byType(LavaPage),
      at: const Alignment(-0.4, 0.2),
      by: const Offset(150, -190),
      lift: 0.5,
    ),
  ],
);
