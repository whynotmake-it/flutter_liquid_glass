import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7.4,
  still: 3.3,
  fade: 0.3,
  steps: [
    Drag(
      0.5,
      1.1,
      find.byType(GlassSearchField),
      by: const Offset(0, -210),
      at: const Alignment(0.7, 0),
      curve: Curves.easeIn,
    ),
    Tap(2, find.text('Tidewater Cafe')),
    Tap(4.3, find.byIcon(CupertinoIcons.location_fill)),
    Drag(
      5.4,
      6,
      find.byType(GlassSearchField),
      by: const Offset(0, 260),
      at: const Alignment(0.7, 0),
      curve: Curves.easeIn,
    ),
  ],
);
