import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2.4,
  before: (tester) => tester.tap(find.text('Watering')),
  steps: [
    Tap(0.6, find.byType(GlassSwitch)),
    Tap(2.2, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    Tap(3.6, find.byType(GlassSwitch)),
  ],
);
