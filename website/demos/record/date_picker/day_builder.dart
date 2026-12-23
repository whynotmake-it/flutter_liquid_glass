import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 0.2,
  steps: [
    Tap(0.5, find.text('20')),
    Tap(1.4, find.text('12')),
    Drag(
      2.1,
      2.8,
      find.byType(GlassDatePicker),
      by: const Offset(-200, 0),
      at: const Alignment(0.6, 0.3),
    ),
    Tap(3.8, find.byType(GlassDatePickerArrowChevron).first),
  ],
);
