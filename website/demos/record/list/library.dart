import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Drag _fling(double from, double by) => Drag(
  from,
  from + 0.3,
  find.byType(GlassPageScaffold),
  by: Offset(0, by),
  at: Alignment(0.2, by < 0 ? 0.6 : -0.5),
  lift: 0.03,
  curve: Curves.easeIn,
);

final script = Script(
  seconds: 7,
  still: 1.9,
  steps: [
    _fling(0.4, -420),
    _fling(1.9, -420),
    _fling(3.6, 460),
    _fling(4.3, 460),
    _fling(5, 460),
  ],
);
