import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.5,
  steps: [
    Tap(0.4, find.text('Sound')),
    Tap(1.7, find.text('First light')),
    Tap(3.2, find.byType(GlassPopUpButton<String>)),
    Tap(4.3, find.text('Harbor')),
  ],
);
