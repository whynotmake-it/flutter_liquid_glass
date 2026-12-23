import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.4,
  steps: [
    Drag(
      0.4,
      2.1,
      find.byType(RawGlassReorderHandle).at(2),
      by: const Offset(0, -142),
      lift: 0.3,
    ),
    Drag(
      3,
      4.4,
      find.byType(RawGlassReorderHandle).at(0),
      by: const Offset(0, 142),
      lift: 0.2,
    ),
  ],
);
