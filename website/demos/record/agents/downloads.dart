import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2.6,
  fade: 0.4,
  steps: [
    Tap(0.5, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    Tap(1.5, find.text('Delete all downloads')),
    Tap(3.3, find.text('Delete')),
  ],
);
