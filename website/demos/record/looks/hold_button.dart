import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.8,
  still: 2.2,
  steps: [
    Press(0.4, 0.95, find.byType(HoldButton)),
    Press(1.6, 2.8, find.byType(HoldButton)),
    Press(3.6, 4.8, find.byType(HoldButton)),
  ],
);
