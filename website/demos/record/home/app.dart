import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7,
  still: 1.5,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      1.3,
      find.byType(ListView).first,
      by: const Offset(0, -260),
      at: const Alignment(0.2, 0.3),
      curve: Curves.easeOut,
    ),
    Drag(
      2,
      3.1,
      find.byIcon(CupertinoIcons.photo_on_rectangle).first,
      to: find.byIcon(CupertinoIcons.heart).first,
      curve: Curves.easeInOutSine,
    ),
    Tap(4, find.byIcon(CupertinoIcons.add).hitTestable()),
    Drag(
      5.4,
      5.8,
      find.text('Dear all,'),
      by: const Offset(0, 420),
      curve: Curves.easeIn,
    ),
  ],
);
