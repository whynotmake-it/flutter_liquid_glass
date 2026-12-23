import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.2,
  steps: [
    Tap(0.5, find.byType(GlassSwitch).last),
    Tap(1.4, find.text('Water the ferns')),
    Tap(2.4, find.byType(GlassSwitch).last),
    Tap(3.2, find.byType(GlassSwitch).first),
  ],
);
