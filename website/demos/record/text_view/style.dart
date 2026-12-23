import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 4,
  still: 2.2,
  before: asIos,
  steps: onIos([
    Drag(
      0.4,
      2.7,
      find.byType(GlassTextView),
      at: const Alignment(-0.6, 0.47),
      by: const Offset(118, 0),
      lift: 0.7,
    ),
  ], leaves: 3.1),
);
