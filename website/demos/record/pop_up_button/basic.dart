import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.5,
  steps: [
    Tap(0.5, find.byType(GlassButton)),
    Tap(1.8, find.text('Once a month')),
    Drag(
      3.2,
      4.8,
      find.byType(GlassButton),
      by: const Offset(10, 101),
      lift: 0.6,
    ),
  ],
);
