import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 0.72,
  steps: [
    Drag(
      0.5,
      1.2,
      find.byType(GlassSwitch).first,
      by: const Offset(26, 0),
      curve: Curves.easeInOutSine,
    ),
    Tap(2, find.byType(GlassSwitch).at(3)),
    Tap(3.2, find.byType(GlassSwitch).at(3)),
    Tap(4, find.byType(GlassSwitch).first),
  ],
);
