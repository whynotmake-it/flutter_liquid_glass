import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.4,
  fade: 0.4,
  steps: [Press(0.5, 4.2, find.byType(GlassButton))],
);
