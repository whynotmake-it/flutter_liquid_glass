import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  steps: [
    Tap(0.5, find.byType(GlassButton)),
    Tap(1.6, find.byType(GlassButton)),
    Tap(2.8, find.byType(GlassButton)),
  ],
);
