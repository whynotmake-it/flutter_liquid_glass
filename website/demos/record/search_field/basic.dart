import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 6,
  before: asIos,
  steps: onIos([
    Press(0.4, 0.75, find.byType(GlassSearchField)),
    const Type(1.1, 2.4, 'ca'),
    Tap(4, find.byType(GlassClearButton)),
  ], leaves: 4.4),
);
