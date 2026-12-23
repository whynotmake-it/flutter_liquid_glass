import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 5,
  still: 2.9,
  before: asIos,
  steps: onIos([
    Tap(0.4, find.byType(GlassTextField), at: const Alignment(0.7, 0)),
    Tap(1.3, find.byType(GlassClearButton)),
    const Type(1.8, 2.7, 'Late trains'),
  ], leaves: 3.7),
);
