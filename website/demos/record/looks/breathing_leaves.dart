import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.8,
  steps: [
    Tap(0.5, find.byType(GlassButton)),
    Tap(4.2, find.byType(GlassButton)),
  ],
);
