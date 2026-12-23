import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.6,
  steps: [
    Tap(0.5, find.byType(GlassButton)),
    Tap(3.5, find.byType(GlassButton)),
  ],
);
