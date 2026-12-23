import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 1.4,
  steps: [
    for (final time in [0.5, 1.8, 3.2]) Tap(time, find.byType(GlassButton)),
  ],
);
