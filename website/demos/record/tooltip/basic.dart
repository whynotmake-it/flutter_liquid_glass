import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_mouse.dart';

Finder _tool(int index) => find.byType(GlassButton).at(index);

final script = Script(
  seconds: 5.4,
  still: 2,
  steps: mouse([
    (0, _tool(0), const Offset(-60, 78)),
    (0.8, _tool(0), const Offset(28, 20)),
    (2.4, _tool(2), const Offset(28, 20)),
    (4.2, _tool(0), const Offset(-60, 78)),
  ]),
);
