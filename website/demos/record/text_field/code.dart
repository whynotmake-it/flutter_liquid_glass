import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 5,
  still: 2.8,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextField)),
    const Type(0.8, 2.4, 'kx492bqq'),
    const Type(3.9, 3.9, ''),
  ], leaves: 4.1),
);
