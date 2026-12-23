import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 2,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      3.3,
      find.byType(GlassContextMenu).at(1),
      by: const Offset(12, 118),
      lift: 1.6,
    ),
  ],
);
