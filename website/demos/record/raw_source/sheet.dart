import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 2,
  steps: [
    Tap(0.5, find.byType(GlassZoomSource)),
    Drag(
      2.5,
      2.9,
      find.byType(GlassZoomSource),
      at: const Alignment(0, -11.5),
      by: const Offset(0, 330),
      lift: 0.05,
      curve: Curves.easeIn,
    ),
  ],
);
