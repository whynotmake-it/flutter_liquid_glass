import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Finder _row(String tile) => find.ancestor(
  of: find.text(tile),
  matching: find.byType(GlassListRow),
);

const _control = Alignment(-0.89, 0);

final script = Script(
  seconds: 4.8,
  still: 0,
  fade: 0.4,
  steps: [
    Tap(0.7, _row('Moon'), at: _control),
    Tap(2, _row('Humidity'), at: _control),
    Tap(3, find.text('Delete')),
  ],
);
