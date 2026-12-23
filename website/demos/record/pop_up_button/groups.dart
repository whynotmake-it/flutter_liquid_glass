import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2.5,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Tap(1.4, find.text('By volume')),
    Tap(2.7, find.text('Cups')),
    Tap(4, find.byType(GlassButton)),
    Tap(4.9, find.text('Grams').last),
  ],
);
