import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tooltip/style.dart';
import 'package:glass_docs_demos/script.dart';

import '_mouse.dart';

final _button = find.byType(RecordButton);

final script = Script(
  seconds: 3.6,
  still: 1.8,
  steps: mouse([
    (0, _button, const Offset(90, -24)),
    (0.7, _button, const Offset(28, 20)),
    (2.7, _button, const Offset(90, -24)),
  ]),
);
