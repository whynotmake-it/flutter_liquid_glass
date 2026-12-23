import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 6,
  still: 3.6,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextField)),
    const Type(
      0.7,
      3.4,
      'The ferry leaves at nine, so meet me at the pier with the tickets. '
      'I bring coffee.',
    ),
    Tap(4.2, find.byType(GlassButton)),
  ], leaves: 4.6),
);
