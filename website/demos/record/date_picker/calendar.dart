import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7.6,
  still: 0.2,
  steps: [
    Tap(0.5, find.byType(GlassDatePickerArrowChevron).last),
    Drag(
      1.5,
      2.2,
      find.byType(GlassDatePicker),
      by: const Offset(200, 0),
      at: const Alignment(-0.5, 0.3),
    ),
    Tap(3.2, find.byType(GlassDatePickerTitleLabel)),
    Tap(4.6, find.byType(GlassDatePickerTitleLabel)),
    Tap(5.6, find.text('21')),
    Tap(6.6, find.text('16')),
  ],
);
