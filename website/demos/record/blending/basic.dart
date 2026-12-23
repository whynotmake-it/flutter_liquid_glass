import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.1,
  steps: [
    Drag(
      0.5,
      2.4,
      find.byIcon(CupertinoIcons.moon_fill),
      by: const Offset(150, -50),
    ),
    Drag(
      3,
      5.2,
      find.byIcon(CupertinoIcons.moon_fill),
      by: const Offset(-150, 50),
      curve: Curves.easeInOutCubic,
    ),
  ],
);
