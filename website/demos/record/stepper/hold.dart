import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 0,
  fade: 0.4,
  steps: [
    Press(
      0.5,
      4.7,
      find.byType(GlassStepper),
      at: const Alignment(0.5, 0),
    ),
  ],
);
