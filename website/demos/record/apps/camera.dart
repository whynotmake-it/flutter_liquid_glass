import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Finder _labelled(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

final script = Script(
  seconds: 7.8,
  still: 4.4,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.6,
      find.byType(RawGlassSlider),
      by: const Offset(-160, 0),
      at: const Alignment(0.5, 0.4),
    ),
    Drag(
      2,
      2.7,
      find.byType(RawGlassSelector),
      by: const Offset(-79, 0),
      at: const Alignment(0.25, 0),
    ),
    Tap(3.2, _labelled('Record')),
    Tap(5.1, _labelled('Stop')),
    Drag(
      5.6,
      6.2,
      find.byType(RawGlassSelector),
      by: const Offset(79, 0),
      at: const Alignment(-0.25, 0),
    ),
    Drag(
      6.2,
      7.1,
      find.byType(RawGlassSlider),
      by: const Offset(180, 0),
      at: const Alignment(-0.5, 0.4),
      lift: 0.05,
    ),
  ],
);
