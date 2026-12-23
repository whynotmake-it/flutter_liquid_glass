import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 0.86,
  steps: [
    for (final time in [0.5, 2.4, 2.72, 4.1])
      Tap(time, find.byType(GlassButton)),
  ],
);
