import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.5,
  steps: [
    Tap(0.7, find.byType(GlassTabBar), at: const Alignment(0.84, 0)),
    Tap(2.7, find.text('Films')),
  ],
);
