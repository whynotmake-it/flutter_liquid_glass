import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _stepper = find.byType(RawGlassStepper);

final script = Script(
  seconds: 5,
  still: 0,
  steps: [
    for (final t in const [0.5, 1.0, 1.5])
      Press(t, t + 0.25, _stepper, at: const Alignment(0.5, 0)),
    for (final t in const [2.6, 3.1, 3.6])
      Press(t, t + 0.25, _stepper, at: const Alignment(-0.5, 0)),
  ],
);
