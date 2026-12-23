import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 6,
  still: 2.8,
  before: asIos,
  steps: onIos([
    Tap(0.5, find.byType(GlassSearchField)),
    const Type(1.3, 2.1, 'may'),
    Tap(
      3.8,
      find.descendant(
        of: find.byType(GlassNavigationBar),
        matching: find.byType(GlassCloseIcon),
      ),
    ),
  ], leaves: 4.6),
);
