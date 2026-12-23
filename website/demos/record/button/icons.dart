import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.play_fill)),
    Drag(
      1.3,
      2.6,
      find.byIcon(CupertinoIcons.forward_fill),
      by: const Offset(30, 14),
      lift: 0.3,
    ),
    Tap(3.3, find.byIcon(CupertinoIcons.pause_fill)),
  ],
);
