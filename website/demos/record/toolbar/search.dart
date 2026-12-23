import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.8,
  still: 2.9,
  steps: [
    Tap(0.5, find.byType(GlassSearchField)),
    const Type(1.6, 2.2, 'fe'),
    Tap(3.7, find.byType(GlassCloseIcon)),
  ],
);
