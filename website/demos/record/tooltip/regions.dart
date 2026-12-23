import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tooltip/regions.dart';
import 'package:glass_docs_demos/script.dart';

import '_mouse.dart';

final _chart = find.byType(Rainfall);

final script = Script(
  seconds: 5.6,
  still: 1.8,
  steps: mouse([
    (0, _chart, const Offset(150, 20)),
    (0.8, _chart, const Offset(248, 80)),
    (2.4, _chart, const Offset(170, 118)),
    (4.4, _chart, const Offset(150, 20)),
  ]),
);
