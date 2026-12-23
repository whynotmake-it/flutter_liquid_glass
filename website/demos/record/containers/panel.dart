import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 2.4,
  steps: [
    Tap(0.6, find.byType(GlassIsland)),
    Tap(3.4, find.text('Done')),
  ],
);
