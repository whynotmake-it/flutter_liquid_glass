import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.6,
  still: 1.4,
  steps: [
    Tap(0.6, find.byType(RawGlassSwitch)),
    Tap(2.4, find.byType(RawGlassSwitch)),
  ],
);
