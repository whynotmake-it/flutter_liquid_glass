import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 5.3,
  fade: 0.4,
  steps: [Press(0.5, 5.4, find.byType(GlassSurface))],
);
