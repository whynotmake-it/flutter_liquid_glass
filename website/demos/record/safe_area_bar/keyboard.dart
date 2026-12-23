import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2.2,
  fade: 0.4,
  steps: [
    Tap(0.5, find.byType(GlassTextField)),
    const Type(1.2, 2.2, 'Bringing cake'),
    Tap(2.7, find.byIcon(CupertinoIcons.arrow_up)),
    Drag(
      3.8,
      4.6,
      find.byType(GlassContentScroll),
      at: const Alignment(0, -0.5),
      by: const Offset(0, 120),
    ),
  ],
);
