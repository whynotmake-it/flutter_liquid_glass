import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 5.5,
  still: 3.4,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextField)),
    const Type(
      0.8,
      3.2,
      'The heron came back this morning and stood by the boat until noon. '
      'You would have loved it.',
    ),
    const Type(4.4, 4.4, ''),
  ], leaves: 4.5),
);
