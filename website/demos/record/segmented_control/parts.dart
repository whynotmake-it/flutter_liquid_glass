import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.6,
  still: 1.35,
  steps: [
    Drag(
      0.5,
      2,
      find.byType(GlassSegmentedControl<String>),
      by: const Offset(97, 0),
      lift: 0.3,
    ),
    Drag(
      2.7,
      3.7,
      find.byType(GlassSegmentedControl<String>),
      by: const Offset(-97, 0),
      at: const Alignment(0.67, 0),
      lift: 0.2,
    ),
  ],
);
