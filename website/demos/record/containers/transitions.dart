import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 0,
  steps: [
    Tap(0.5, find.byType(GlassButton)),
    Tap(2.4, find.byType(GlassButton)),
  ],
);
