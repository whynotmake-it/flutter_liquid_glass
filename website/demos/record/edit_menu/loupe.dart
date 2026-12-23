import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 5,
  still: 2,
  before: asIos,
  steps: onIos([
    Drag(
      0.5,
      3.3,
      find.byType(GlassTextField),
      at: const Alignment(-0.6, 0),
      by: const Offset(170, 0),
      lift: 0.8,
    ),
  ], leaves: 4),
);
