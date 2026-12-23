import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 4.5,
  still: 1.9,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassSearchField)),
    const Type(0.8, 1.8, 'Lemons, eggs'),
    Tap(3, find.byType(GlassClearButton)),
  ], leaves: 3.4),
);
