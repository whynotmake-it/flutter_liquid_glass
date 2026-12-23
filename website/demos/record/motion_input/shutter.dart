import 'package:apple_liquid_glass/motion.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 3.2,
  fade: 0.4,
  steps: [
    Tap(0.6, find.byType(InputRegion).last),
    Press(1.8, 3.8, find.byType(InputRegion).last),
  ],
);
