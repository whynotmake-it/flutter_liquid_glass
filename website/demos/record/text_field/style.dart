import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 4.5,
  still: 1.9,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextField)),
    const Type(0.7, 1.7, 'Olive oil cake'),
    const Type(3.3, 3.3, ''),
  ], leaves: 3.5),
);
