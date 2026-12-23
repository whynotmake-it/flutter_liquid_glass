import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Finder _handle(String name) => find.descendant(
  of: find
      .ancestor(of: find.text(name), matching: find.byType(ClipRSuperellipse))
      .first,
  matching: find.byType(RawGlassReorderHandle),
);

final script = Script(
  seconds: 5,
  still: 1.4,
  steps: [
    Drag(0.6, 1.8, _handle('Coast road'), by: const Offset(0, 220), lift: 0.2),
    Drag(2.8, 4, _handle('Coast road'), by: const Offset(0, -220), lift: 0.2),
  ],
);
