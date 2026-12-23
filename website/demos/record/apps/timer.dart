import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/apps/timer.dart' show Dial;
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 8,
  still: 1.8,
  steps: [
    Drag(
      0.5,
      2,
      find.byType(Dial),
      at: const Alignment(0.55, -0.68),
      by: const Offset(16, 200),
      lift: 0.3,
    ),
    Tap(2.5, find.text('Start')),
    Tap(6, find.byIcon(CupertinoIcons.xmark)),
    Tap(6.8, find.text('Eggs')),
  ],
);
