import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 6,
  still: 2.9,
  before: asIos,
  steps: onIos([
    Tap(0.5, find.byType(GlassSearchField)),
    const Type(1.6, 2.3, 'may'),
    Tap(4, find.byType(GlassCloseIcon)),
  ], leaves: 4.8),
);
