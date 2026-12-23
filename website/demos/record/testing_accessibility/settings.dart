import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7.8,
  still: 2,
  steps: [
    for (var i = 0; i < 6; i++) Tap(0.9 + i * 1.15, find.byType(GlassToolbar)),
  ],
);
