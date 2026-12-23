import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final _view = find.byType(RawGlassTextField);

final script = Script(
  seconds: 4.5,
  still: 0.9,
  before: asIos,
  steps: onIos([
    Drag(0.4, 1.4, _view, by: const Offset(0, -70)),
    Drag(2.4, 3.3, _view, by: const Offset(0, 80)),
  ], leaves: 3.6),
);
