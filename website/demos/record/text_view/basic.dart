import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final _view = find.byType(GlassTextView);

final script = Script(
  seconds: 6,
  still: 3.2,
  before: asIos,
  steps: onIos([
    Drag(0.4, 1.2, _view, by: const Offset(0, -110)),
    Drag(
      2,
      3.8,
      _view,
      at: const Alignment(-0.3, 0.42),
      by: const Offset(110, 0),
      lift: 0.7,
    ),
    Drag(4.6, 5.2, _view, by: const Offset(0, 130)),
  ], leaves: 4.2),
);
