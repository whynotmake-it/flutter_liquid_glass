import 'package:flutter/services.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 0,
  before: (tester) => tester.sendKeyEvent(LogicalKeyboardKey.tab),
);
