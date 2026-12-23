import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.8,
  still: 2.9,
  steps: [
    Tap(0.5, find.byIcon(CupertinoIcons.square_pencil)),
    Drag(
      2.3,
      3.2,
      find.byType(GlassPageScaffold).last,
      by: const Offset(0, 260),
      at: const Alignment(0, -0.3),
      lift: 0.1,
    ),
  ],
);
