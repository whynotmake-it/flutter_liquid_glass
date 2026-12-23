import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final _email = find.byType(GlassTextField);
final _password = find.byType(GlassTextField).at(1);
final _eye = find.descendant(
  of: _password,
  matching: find.byType(GlassButton),
);

final script = Script(
  seconds: 6,
  still: 3.9,
  fade: 0.4,
  before: asIos,
  steps: onIos([
    Tap(0.4, _email),
    const Type(0.7, 1.2, 'june'),
    Tap(1.6, _password),
    Tap(2.1, _eye),
    const Type(2.7, 3.5, 'fernhill'),
    Tap(4.2, _email),
    const Type(4.5, 5, 'june@fern.co'),
  ], leaves: 5.2),
);
