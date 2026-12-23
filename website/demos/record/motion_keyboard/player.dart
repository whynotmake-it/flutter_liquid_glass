import 'package:flutter/services.dart';
import 'package:glass_docs_demos/script.dart';

import '_press.dart';

final script = Script(
  seconds: 4.6,
  still: 2,
  touches: false,
  steps: [
    ...press(0.6, LogicalKeyboardKey.space),
    ...press(1.4, LogicalKeyboardKey.keyL),
    ...press(2.4, LogicalKeyboardKey.keyJ),
    ...press(3.4, LogicalKeyboardKey.space),
  ],
);
