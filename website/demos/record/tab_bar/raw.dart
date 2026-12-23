import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/animation.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7,
  still: 1.7,
  steps: [
    Drag(
      0.5,
      3,
      find.byIcon(CupertinoIcons.sun_max_fill),
      to: find.byIcon(CupertinoIcons.book_fill),
      lift: 0.4,
      curve: Curves.easeInOutSine,
    ),
    Drag(
      4,
      5.9,
      find.byIcon(CupertinoIcons.book_fill),
      to: find.byIcon(CupertinoIcons.sun_max_fill),
      lift: 0.3,
      curve: Curves.easeInOutSine,
    ),
  ],
);
