import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

Finder _segment(String label) => find.descendant(
  of: find.byType(GlassSegmentedControl<GlassListLayout>),
  matching: find.text(label),
);

final script = Script(
  seconds: 5.4,
  steps: [
    Tap(0.8, _segment('Grouped')),
    Tap(2.4, _segment('Plain')),
    Tap(4.1, _segment('Inset')),
  ],
);
