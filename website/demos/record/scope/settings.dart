import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 2.4,
  steps: [
    Tap(0.5, find.text('Pink').first),
    Tap(1.5, find.byType(GlassSwitch).first),
    Tap(2.7, find.byType(GlassSwitch).last),
    Tap(3.8, find.byType(GlassSwitch).last),
    Tap(4.7, find.byType(GlassSwitch).first),
    Tap(5.5, find.text('Blue').first),
  ],
);
