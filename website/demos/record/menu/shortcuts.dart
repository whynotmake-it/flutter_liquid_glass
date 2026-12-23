import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

Do _key(double at, LogicalKeyboardKey key) =>
    Do(at, (tester) => tester.sendKeyEvent(key));

final script = Script(
  seconds: 5,
  still: 2.2,
  fade: 0.4,
  before: (tester) async {
    Focus.of(
      tester.element(
        find.descendant(
          of: find.byType(GlassButton),
          matching: find.byType(Text),
        ),
      ),
    ).requestFocus();
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
  },
  steps: [
    _key(0.5, LogicalKeyboardKey.enter),
    _key(1.4, LogicalKeyboardKey.arrowDown),
    _key(1.8, LogicalKeyboardKey.arrowDown),
    _key(2.6, LogicalKeyboardKey.keyR),
    _key(3.6, LogicalKeyboardKey.escape),
  ],
);
