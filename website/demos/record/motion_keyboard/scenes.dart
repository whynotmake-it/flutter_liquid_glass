import 'package:flutter/services.dart';
import 'package:glass_docs_demos/script.dart';

import '_press.dart';

final script = Script(
  seconds: 5.6,
  still: 1.5,
  touches: false,
  before: (tester) => tester.sendKeyEvent(LogicalKeyboardKey.tab),
  steps: [
    ...press(0.6, LogicalKeyboardKey.arrowRight),
    ...press(1.1, LogicalKeyboardKey.arrowDown),
    ...press(1.7, LogicalKeyboardKey.enter),
    ...press(2.5, LogicalKeyboardKey.arrowRight),
    ...press(3.1, LogicalKeyboardKey.arrowUp),
    ...press(3.6, LogicalKeyboardKey.arrowLeft),
    ...press(4.1, LogicalKeyboardKey.arrowLeft),
    ...press(4.7, LogicalKeyboardKey.enter),
  ],
);
