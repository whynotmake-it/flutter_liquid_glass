import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 2.6,
  steps: [
    Tap(0.5, find.byType(GlassSearchField)),
    const Type(1.4, 2, 'fi'),
    Tap(3.6, find.byType(GlassCloseIcon)),
  ],
);
