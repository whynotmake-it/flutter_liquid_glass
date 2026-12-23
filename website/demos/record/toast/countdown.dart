import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.9,
  steps: [Tap(0.5, find.widgetWithText(GlassButton, 'Send'))],
);
