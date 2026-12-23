import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 0.2,
  steps: [
    Tap(0.5, find.text('18')),
    Tap(1.2, find.text('20')),
    Tap(2, find.byType(GlassDatePickerArrowChevron).last),
    Tap(3.2, find.byType(GlassDatePickerArrowChevron).first),
    Tap(4.2, find.text('17')),
  ],
);
