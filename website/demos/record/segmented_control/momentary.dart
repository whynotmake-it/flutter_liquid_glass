import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3.8,
  still: 0.62,
  steps: [
    Tap(
      0.5,
      find.byType(GlassSegmentedControl<int>),
      at: const Alignment(0.67, 0),
    ),
    Tap(
      1.1,
      find.byType(GlassSegmentedControl<int>),
      at: const Alignment(0.67, 0),
    ),
    Tap(
      1.7,
      find.byType(GlassSegmentedControl<int>),
      at: const Alignment(0.67, 0),
    ),
    Tap(2.8, find.byType(GlassSegmentedControl<int>)),
  ],
);
