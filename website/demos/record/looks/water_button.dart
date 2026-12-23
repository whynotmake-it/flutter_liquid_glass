import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.62,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Tap(1.5, find.byType(GlassButton)),
    Tap(2.7, find.byType(GlassButton)),
    Tap(3.8, find.byType(GlassButton)),
  ],
);
