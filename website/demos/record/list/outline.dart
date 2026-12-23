import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Finder _row(String name) => find.ancestor(
  of: find.text(name),
  matching: find.byType(GlassListRow),
);

const _chevron = Alignment(0.86, 0);

final script = Script(
  seconds: 5.6,
  still: 1.9,
  steps: [
    Tap(0.7, _row('Owls'), at: _chevron),
    Tap(2.2, _row('Birds'), at: _chevron),
    Tap(3.3, _row('Birds'), at: _chevron),
    Tap(4.4, _row('Owls'), at: _chevron),
  ],
);
