import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 2.2,
  steps: [
    Tap(0.7, find.text('Winter')),
    Tap(
      3,
      find.descendant(
        of: find.byType(GlassTabBar),
        matching: find.text('Albums'),
      ),
    ),
  ],
);
