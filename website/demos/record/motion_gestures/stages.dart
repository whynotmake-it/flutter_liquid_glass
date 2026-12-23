import 'package:apple_liquid_glass/motion.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 1.6,
  fade: 0.4,
  steps: [
    Press(0.5, 2, find.byType(InputRegion).last),
    Tap(3, find.byType(InputRegion).last),
    Press(4.1, 5.4, find.byType(InputRegion).last),
  ],
);
