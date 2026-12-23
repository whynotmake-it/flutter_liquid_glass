import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 2.6,
  fade: 0.4,
  steps: [
    Tap(0.6, find.byType(GlassTextField)),
    const Type(1.4, 2.4, 'Low tide'),
    Tap(3.1, find.text('Done')),
  ],
);
