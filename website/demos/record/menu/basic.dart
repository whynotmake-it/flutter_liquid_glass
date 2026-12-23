import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.2,
  still: 2,
  steps: [
    Drag(
      0.5,
      2.6,
      find.byType(GlassButton),
      by: const Offset(18, 90),
      lift: 0.7,
    ),
    Tap(3.7, find.byType(GlassButton)),
    Tap(4.7, find.text('Unfavorite')),
  ],
);
