import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.2,
  still: 0.2,
  steps: [
    Tap(0.6, find.byType(GlassDatePickerTitleLabel)),
    Tap(2.6, find.byType(GlassDatePickerTitleLabel)),
  ],
);
