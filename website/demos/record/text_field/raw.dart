import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 4.5,
  still: 2.6,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(RawGlassTextField)),
    const Type(0.8, 2.2, '41920'),
    const Type(3.3, 3.3, ''),
  ], leaves: 3.5),
);
