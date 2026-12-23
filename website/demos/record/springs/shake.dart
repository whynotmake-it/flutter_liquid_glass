import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3,
  still: 0.72,
  steps: [Tap(0.5, find.byType(GlassButton))],
);
