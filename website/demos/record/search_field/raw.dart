import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 4,
  still: 1.7,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(RawGlassSearchField)),
    const Type(0.8, 1.6, 'OSAKA'),
    const Type(2.8, 2.8, ''),
  ], leaves: 3),
);
