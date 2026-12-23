import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 6,
  still: 3,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextField), at: const Alignment(-0.4, 0)),
    const Type(0.7, 1.6, 'Kyoto in April'),
    Drag(
      2,
      3.7,
      find.byType(GlassTextField),
      at: const Alignment(-0.15, 0),
      by: const Offset(-70, 0),
      lift: 0.7,
    ),
    Tap(4.5, find.byType(GlassClearButton)),
  ], leaves: 5),
);
