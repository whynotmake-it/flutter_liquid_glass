import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 1.9,
  steps: [
    Drag(
      0.4,
      2.2,
      find.byType(GlassButton),
      by: const Offset(14, 60),
      lift: 0.7,
    ),
  ],
);
