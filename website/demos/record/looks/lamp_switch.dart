import 'package:apple_liquid_glass_example/looks/lamp_switch.dart';
import 'package:glass_docs_demos/script.dart';

final _lamps = find.byType(LampSwitch);

final script = Script(
  seconds: 5,
  still: 1.65,
  steps: [
    Tap(0.4, _lamps.at(0)),
    Tap(1.1, _lamps.at(2)),
    Tap(1.7, _lamps.at(1)),
    Tap(2.8, _lamps.at(0)),
    Tap(3.3, _lamps.at(1)),
    Tap(3.8, _lamps.at(2)),
  ],
);
