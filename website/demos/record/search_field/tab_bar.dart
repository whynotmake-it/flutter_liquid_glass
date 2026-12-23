import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

final script = Script(
  seconds: 7,
  still: 3.4,
  before: asIos,
  steps: onIos([
    Tap(0.5, find.byType(GlassSearchIcon)),
    const Type(1.9, 2.7, 'may'),
    Tap(4.2, find.byType(GlassCloseIcon)),
    Tap(5.2, find.byIcon(CupertinoIcons.compass)),
  ], leaves: 5.9),
);
