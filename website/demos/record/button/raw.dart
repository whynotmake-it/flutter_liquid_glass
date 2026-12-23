import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 0,
  steps: [
    Press(0.5, 0.9, find.byType(RawGlassButton)),
    Press(2.3, 2.7, find.byType(RawGlassButton)),
  ],
);
