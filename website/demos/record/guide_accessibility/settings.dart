import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final _switches = find.byType(GlassSwitch);

final script = Script(
  seconds: 6,
  still: 1.4,
  steps: [
    Tap(0.5, _switches.at(0)),
    Tap(1.7, _switches.at(1)),
    Tap(2.9, _switches.at(3)),
    Tap(4.1, _switches.at(0)),
    Tap(4.5, _switches.at(1)),
    Tap(4.9, _switches.at(3)),
  ],
);
