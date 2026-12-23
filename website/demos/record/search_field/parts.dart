import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 5,
  still: 2.1,
  before: asIos,
  steps: onIos([
    Press(0.4, 0.9, find.byType(GlassSearchField)),
    const Type(1.2, 2, 'Erg Chebbi'),
    Tap(3.5, find.byType(GlassClearButton)),
  ], leaves: 3.9),
);
