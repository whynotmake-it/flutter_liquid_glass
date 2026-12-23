import 'package:flutter/services.dart';
import 'package:glass_docs_demos/script.dart';

/// Holds [key] down for a sixth of a second from [start].
List<Step> press(double start, LogicalKeyboardKey key) => [
  Do(start, (tester) => tester.sendKeyDownEvent(key)),
  Do(start + 0.16, (tester) => tester.sendKeyUpEvent(key)),
];
