import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Finder _row(String song) => find.ancestor(
  of: find.text(song),
  matching: find.byType(GlassListRow),
);

final script = Script(
  seconds: 6.4,
  still: 2.1,
  fade: 0.4,
  steps: [
    Tap(0.5, find.text('Edit')),
    Drag(
      1.3,
      2.5,
      find.descendant(
        of: _row('North Face'),
        matching: find.byType(RawGlassReorderHandle),
      ),
      by: const Offset(0, -150),
      lift: 0.2,
    ),
    Tap(3.3, _row('Paper Lanterns'), at: const Alignment(-0.89, 0)),
    Tap(4.2, find.text('Delete')),
    Tap(5.2, find.text('Done')),
  ],
);
