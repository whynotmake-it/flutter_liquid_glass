import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.2,
  still: 1.8,
  steps: [
    Tap(0.5, find.widgetWithText(GlassButton, 'Upload album')),
    Tap(2.3, find.widgetWithText(GlassButton, 'Try again')),
  ],
);
