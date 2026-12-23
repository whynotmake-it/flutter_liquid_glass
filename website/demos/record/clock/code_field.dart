import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2,
  before: (tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byType(GestureDetector));
      await tester.pump(const Duration(milliseconds: 200));
    }
  },
  steps: [
    for (final time in [0.7, 1.1, 3.4, 3.7, 4.5])
      Tap(time, find.byType(GestureDetector), at: const Alignment(0, 0.86)),
  ],
);
