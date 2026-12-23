import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Drag _flick(double start, Offset by) => Drag(
  start,
  start + 0.3,
  find.byType(InputRegion).last,
  by: by,
  lift: 0.08,
  curve: Curves.easeIn,
);

final script = Script(
  seconds: 6,
  still: 0.94,
  steps: [
    _flick(0.5, const Offset(120, 14)),
    _flick(1.8, const Offset(-10, 70)),
    _flick(3.1, const Offset(-110, -12)),
    _flick(4.4, const Offset(8, -70)),
  ],
);
