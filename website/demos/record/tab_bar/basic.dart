import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/animation.dart';
import 'package:glass_docs_demos/script.dart';

Finder _tab(String label) => find.descendant(
  of: find.byType(GlassTabBar),
  matching: find.text(label),
);

final script = Script(
  seconds: 7,
  still: 1.45,
  steps: [
    Drag(0.5, 2.5, _tab('Explore'), to: _tab('Saved'), lift: 0.35),
    Drag(
      3.9,
      5.6,
      _tab('Saved'),
      to: _tab('Explore'),
      lift: 0.3,
      curve: Curves.easeInOutCubic,
    ),
  ],
);
