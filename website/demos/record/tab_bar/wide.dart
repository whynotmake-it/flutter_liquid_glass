import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

Finder _tab(String label) => find.descendant(
  of: find.byType(GlassTabBar),
  matching: find.text(label),
);

final script = Script(
  seconds: 6,
  still: 1.4,
  steps: [
    Drag(0.6, 2.2, _tab('Mountains'), to: _tab('Coasts'), lift: 0.3),
    Drag(3.4, 4.8, _tab('Coasts'), to: _tab('Mountains'), lift: 0.3),
  ],
);
